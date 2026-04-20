import Foundation

public struct ScreenLockCommand: Sendable, Equatable {
    public let executablePath: String
    public let arguments: [String]
    public let availabilityProbePath: String

    public init(
        executablePath: String,
        arguments: [String],
        availabilityProbePath: String? = nil
    ) {
        self.executablePath = executablePath
        self.arguments = arguments
        self.availabilityProbePath = availabilityProbePath ?? executablePath
    }
}

public enum ScreenLockCommandRunnerError: Error {
    case noAvailableCommand
}

public struct ScreenLockCommandRunner: ScreenLockCommandRunning {
    private let commands: [ScreenLockCommand]
    private let executableLookup: @Sendable (String) -> Bool
    private let commandExecutor: @Sendable (ScreenLockCommand) throws -> LockCommandContext

    public init(
        commands: [ScreenLockCommand] = Self.defaultCommands,
        executableLookup: @escaping @Sendable (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) },
        processFactory: @escaping @Sendable () -> Process = { Process() }
    ) {
        self.commands = commands
        self.executableLookup = executableLookup
        self.commandExecutor = { command in
            try Self.executeWithProcess(command, processFactory: processFactory)
        }
    }

    package init(
        commands: [ScreenLockCommand],
        executableLookup: @escaping @Sendable (String) -> Bool,
        commandExecutor: @escaping @Sendable (ScreenLockCommand) throws -> LockCommandContext
    ) {
        self.commands = commands
        self.executableLookup = executableLookup
        self.commandExecutor = commandExecutor
    }

    public func run() throws -> LockCommandContext {
        let availableCommands = commands.filter {
            executableLookup($0.executablePath) && executableLookup($0.availabilityProbePath)
        }
        guard !availableCommands.isEmpty else {
            throw ScreenLockCommandRunnerError.noAvailableCommand
        }

        var lastFailure: Error?
        var lastContext: LockCommandContext?

        for command in availableCommands {
            do {
                let context = try commandExecutor(command)
                if context.terminationStatus == 0 {
                    return context
                }
                lastContext = context
            } catch {
                lastFailure = error
            }
        }

        if let lastContext {
            return lastContext
        }

        throw lastFailure ?? ScreenLockCommandRunnerError.noAvailableCommand
    }

    public static let defaultCommands: [ScreenLockCommand] = [
        .init(
            executablePath: "/System/Library/CoreServices/Menu Extras/User.menu/Contents/Resources/CGSession",
            arguments: ["-suspend"]
        ),
        .init(
            executablePath: "/usr/bin/osascript",
            arguments: [
                "-e",
                "tell application \"System Events\" to key code 12 using {control down, command down}"
            ]
        )
    ]

    private static func executeWithProcess(
        _ command: ScreenLockCommand,
        processFactory: @escaping @Sendable () -> Process = { Process() }
    ) throws -> LockCommandContext {
        let process = processFactory()
        process.executableURL = URL(fileURLWithPath: command.executablePath)
        process.arguments = command.arguments

        let startedAt = Date()
        try process.run()
        process.waitUntilExit()

        return .init(startedAt: startedAt, terminationStatus: process.terminationStatus)
    }
}
