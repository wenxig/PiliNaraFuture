final _clock = Stopwatch()..start();

/// Monotonic time for durations and local deadlines. Never persisted.
Duration elapsedTime() => _clock.elapsed;
