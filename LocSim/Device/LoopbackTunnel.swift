import Foundation
import LocSimCore
import Network

/// External-loopback variant for free Apple ID sideloading.
///
/// The upstream app ships its own packet-tunnel extension, which needs the
/// Network Extension entitlement that a free Personal Team cannot sign.
/// This variant therefore does not start any tunnel itself: the user enables
/// a loopback tunnel for 10.7.0.1 in another app (Clash Mi, WireGuard,
/// sing-box, ...), and `start()` only probes whether this iPhone's Remote
/// Pairing service is reachable through it. The public API matches the
/// upstream class so `SimulationSession` needs no changes.
@MainActor
final class LoopbackTunnel {
    /// Kept for API compatibility; there is no VPN of our own to take over with.
    var allowTakeover = false
    /// Kept for API compatibility; an external tunnel dropping is noticed by
    /// the device link failing, not by a status notification here.
    var onDrop: (() -> Void)?

    /// Counts starts, so a stop requested before one of them can step aside.
    private(set) var startCount = 0

    /// Probes the Remote Pairing service through the external loopback tunnel.
    /// Throws a user-actionable error when it is not reachable, which almost
    /// always means the loopback tunnel is off or Wi-Fi is not joined.
    func start() async throws {
        startCount += 1
        allowTakeover = false
        let reachable = await Self.probe(host: TunnelAddress.peer, port: PairingPorts.fallback)
        guard reachable else {
            throw DeviceError(
                .localTunnel,
                "外部回环隧道未开启或不可达：请先连接 Wi-Fi，并在 Clash Mi / WireGuard / "
                    + "sing-box 中开启 10.7.0.1 回环隧道后重试。"
                    + " (External loopback tunnel unreachable: join Wi-Fi and enable the "
                    + "10.7.0.1 loopback tunnel in Clash Mi / WireGuard / sing-box, then try again.)")
        }
    }

    /// Nothing to stop: the external tunnel belongs to the user and to the
    /// app that provides it. Turning it off is their decision, and SideStore
    /// refresh needs it too.
    func stopLeftover(since token: Int) async {}

    func stop() async {}

    /// No heartbeat: there is no extension of ours to keep alive.
    func beat() {}

    /// No configuration of ours exists, so starting never prompts.
    func hasConfiguration() async -> Bool { true }

    /// One short TCP connect attempt. Any answer from the service counts;
    /// the pairing handshake itself happens later over a fresh connection.
    private nonisolated static func probe(host: String, port: UInt16) async -> Bool {
        guard let nwPort = NWEndpoint.Port(rawValue: port) else { return false }
        let connection = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
        let queue = DispatchQueue(label: "com.weng.virtualloc.loopback-probe")
        return await withCheckedContinuation { continuation in
            let box = ProbeBox(continuation: continuation, connection: connection)
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    box.finish(true)
                case .failed, .cancelled:
                    box.finish(false)
                default:
                    // .waiting (no route yet) is left to the timeout: it can
                    // still recover once the tunnel path comes up.
                    break
                }
            }
            queue.asyncAfter(deadline: .now() + 2.5) { box.finish(false) }
            connection.start(queue: queue)
        }
    }

    /// Resumes the probe continuation exactly once, from whichever of the
    /// state handler and the timeout fires first.
    private final class ProbeBox: @unchecked Sendable {
        private let lock = NSLock()
        private var continuation: CheckedContinuation<Bool, Never>?
        private let connection: NWConnection

        init(continuation: CheckedContinuation<Bool, Never>, connection: NWConnection) {
            self.continuation = continuation
            self.connection = connection
        }

        func finish(_ reachable: Bool) {
            lock.lock()
            let pending = continuation
            continuation = nil
            lock.unlock()
            guard let pending else { return }
            connection.stateUpdateHandler = nil
            connection.cancel()
            pending.resume(returning: reachable)
        }
    }
}
