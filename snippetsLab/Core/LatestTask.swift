import Foundation

/// Coalesces identical updates and publishes only the latest result to the view.
@MainActor
final class LatestTask<Input: Equatable> {
  private var input: Input?
  private var task: Task<Void, Never>?

  deinit { task?.cancel() }

  func cancel() {
    task?.cancel()
    task = nil
    input = nil
  }

  func run<Output>(
    for input: Input,
    delay: Duration = .zero,
    operation: @escaping @MainActor () async -> Output,
    apply: @escaping @MainActor (Output) -> Void
  ) {
    guard input != self.input else { return }
    self.input = input
    task?.cancel()
    task = Task {
      if delay > .zero { try? await Task.sleep(for: delay) }
      guard !Task.isCancelled else { return }
      let output = await operation()
      guard !Task.isCancelled else { return }
      apply(output)
    }
  }
}
