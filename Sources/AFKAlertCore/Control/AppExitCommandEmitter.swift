import Foundation

public protocol AppExitCommandEmitter {
    func emit(_ command: AppExitCommand)
}
