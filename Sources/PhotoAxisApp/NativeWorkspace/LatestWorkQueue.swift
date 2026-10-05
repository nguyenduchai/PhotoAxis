import Foundation

/// One running operation and one replaceable pending input. Completed intermediate
/// frames may be shown; cancellation starts a new epoch and cannot revive an old view.
@MainActor final class LatestWorkQueue<Input, Output> {
    typealias Operation = @MainActor (Input) async throws -> Output
    private let operation: Operation
    private let completion: @MainActor (Input, Result<Output, any Error>) -> Void
    private var pending: Input?
    private var task: Task<Void, Never>?
    private var epoch = UUID()
    private(set) var replacedInputs = 0
    init(operation: @escaping Operation, completion: @escaping @MainActor (Input, Result<Output, any Error>) -> Void) {
        self.operation = operation; self.completion = completion
    }
    func submit(_ input: Input) {
        if pending != nil { replacedInputs += 1 }; pending = input; start()
    }
    func cancel() { epoch = UUID(); pending = nil; task?.cancel() }
    private func start() {
        guard task == nil, pending != nil else { return }
        let token = epoch
        task = Task { [weak self] in
            guard let self else { return }
            while epoch == token, !Task.isCancelled, let input = pending {
                pending = nil
                let result: Result<Output, any Error>
                do { result = .success(try await operation(input)) } catch { result = .failure(error) }
                if epoch == token, !Task.isCancelled { completion(input, result) }
            }
            task = nil; start()
        }
    }
}
