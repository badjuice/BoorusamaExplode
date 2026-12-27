import 'dart:async';
import 'dart:collection';

/// A queue that processes jobs serially, one after another.
///
/// [J] is the type of the job data.
/// [R] is the type of the result returned by the processor.
class SerialJobQueue<J, R> {
  SerialJobQueue(this._processor, {this.jobTimeout, this.onTimeout});

  final Future<R> Function(J) _processor;

  /// A job that takes longer is abandoned with a [TimeoutException], so one
  /// job that never completes can't hold up every job queued after it.
  final Duration? jobTimeout;
  final void Function(J data)? onTimeout;
  final Queue<_Job<J, R>> _queue = Queue();
  bool _isProcessing = false;

  /// Jobs waiting, not counting the one being processed.
  int get length => _queue.length;

  /// Adds data to the queue and returns a Future that completes
  /// when this specific item has been processed.
  Future<R> add(J data) {
    final completer = Completer<R>();
    _queue.add(_Job(data, completer));

    // Trigger the processing loop if it's not already running
    _processQueue();

    return completer.future;
  }

  Future<void> _processQueue() async {
    // If already running, do nothing. The loop will pick up the new item.
    if (_isProcessing) return;

    _isProcessing = true;

    while (_queue.isNotEmpty) {
      final job = _queue.removeFirst();
      try {
        // Await the processing to ensure order
        final pending = _processor(job.data);
        final result = switch (jobTimeout) {
          null => await pending,
          final limit => await pending.timeout(
            limit,
            onTimeout: () {
              onTimeout?.call(job.data);
              throw TimeoutException('Job took longer than $limit', limit);
            },
          ),
        };
        job.completer.complete(result);
      } catch (e, stack) {
        job.completer.completeError(e, stack);
      }
    }

    _isProcessing = false;
  }
}

// Simple container for the data and the completer
class _Job<J, R> {
  _Job(this.data, this.completer);

  final J data;
  final Completer<R> completer;
}
