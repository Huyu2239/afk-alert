import Foundation

public protocol ControlStatePublisher {
    func publish(_ settings: RuntimeSettings)
}
