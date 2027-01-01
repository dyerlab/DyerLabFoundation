//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TaskCancellation.swift
//  PopulationGenetics
//
//  Lets work on several cores notice that its task was cancelled.
//
//  Created by Rodney Dyer on 2026.12.30.
//  Copyright (c) 2021-2027 Administravia LLC.  All Rights Reserved.
//

/// Whether the task that started some work has been cancelled, readable from the threads doing the work.
///
/// `Task.isCancelled` is always `false` on a Dispatch thread. The task must wait for the work, as it does for
/// ``concurrentMap(count:_:)``, so that it outlives this value.
struct TaskCancellation: @unchecked Sendable {
    /// The task this was created in, if any.
    private let task = withUnsafeCurrentTask { $0 }

    /// Whether the task was cancelled; `false` if the work wasn't started from a task.
    var isCancelled: Bool { task?.isCancelled ?? false }
}
