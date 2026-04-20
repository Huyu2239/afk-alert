import Foundation

public final class FeedbackPresentationCoordinator {
    private let surfaces: [any PresentationSurface]
    private let builder: FeedbackContentBuilder

    public init(
        surfaces: [any PresentationSurface],
        builder: FeedbackContentBuilder = FeedbackContentBuilder()
    ) {
        self.surfaces = surfaces
        self.builder = builder
    }

    public func present(daily: DailyLockMissCount, total: TotalLockMissCount? = nil) {
        guard let content = builder.build(daily: daily, total: total) else {
            return
        }

        for surface in surfaces {
            do {
                try surface.render(content)
            } catch {
                continue
            }
        }
    }
}
