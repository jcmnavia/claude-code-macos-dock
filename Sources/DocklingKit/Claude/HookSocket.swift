import Darwin
import Foundation

/// A local mailbox between the Claude Code hook and the app. Nothing leaves this Mac, and when the app is not
/// running a message is simply dropped, so Claude Code never waits.
public enum HookSocket {
    public static var folder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Dockling", isDirectory: true)
    }

    public static var path: String {
        ProcessInfo.processInfo.environment["DOCKLING_SOCKET"] ?? folder.appendingPathComponent("hook.sock").path
    }

    private static func withAddress<T>(_ path: String, _ body: (UnsafePointer<sockaddr>, socklen_t) -> T) -> T? {
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8)
        guard bytes.count < MemoryLayout.size(ofValue: address.sun_path) else { return nil }
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: bytes) }
        return withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { body($0, socklen_t(MemoryLayout<sockaddr_un>.size)) }
        }
    }

    @discardableResult
    public static func send(_ event: HookEvent, to path: String = path) -> Bool {
        guard let data = try? JSONEncoder().encode(event) else { return false }
        let handle = socket(AF_UNIX, SOCK_DGRAM, 0)
        guard handle >= 0 else { return false }
        defer { close(handle) }
        _ = fcntl(handle, F_SETFL, O_NONBLOCK)
        let sent = withAddress(path) { address, length in
            data.withUnsafeBytes { sendto(handle, $0.baseAddress, $0.count, 0, address, length) }
        }
        return sent == data.count
    }

    /// Opens the mailbox and returns its file descriptor, or nil. Only this user can write to it.
    public static func open(at path: String = path) -> Int32? {
        try? FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        let handle = socket(AF_UNIX, SOCK_DGRAM, 0)
        guard handle >= 0 else { return nil }
        // Only ever clear away an old socket, never some other file.
        var info = stat()
        if lstat(path, &info) == 0 {
            guard info.st_mode & S_IFMT == S_IFSOCK else { close(handle); return nil }
            unlink(path)
        }
        guard withAddress(path, { bind(handle, $0, $1) }) == 0 else { close(handle); return nil }
        chmod(path, 0o600)
        _ = fcntl(handle, F_SETFL, O_NONBLOCK)
        return handle
    }

    /// Takes every waiting message.
    public static func drain(_ handle: Int32) -> [HookEvent] {
        var events: [HookEvent] = []
        var buffer = [UInt8](repeating: 0, count: 4096)
        while true {
            let count = recv(handle, &buffer, buffer.count, 0)
            guard count > 0 else { return events }
            if let event = try? JSONDecoder().decode(HookEvent.self, from: Data(buffer[0..<count])) { events.append(event) }
        }
    }
}
