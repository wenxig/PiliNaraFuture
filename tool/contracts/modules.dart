import 'package:collection/collection.dart';

List<List<String>> cyclesOf(Map<String, Set<String>> graph) =>
    stronglyConnectedComponents(graph)
        .where((c) => c.length > 1 || graph[c.single]!.contains(c.single))
        .map((c) => c.toList()..sort())
        .toList()
      ..sort((a, b) {
        final size = b.length.compareTo(a.length);
        return size != 0 ? size : a.first.compareTo(b.first);
      });

/// A file graph can be acyclic even if two modules need each other through
/// different entry points. Project files onto their owning directory. Trace
/// through helpers outside that directory until the next module boundary.
final class ModuleGraph {
  ModuleGraph(this.directory, Map<String, Set<String>> files) {
    final owners = <String, String>{};
    final members = <String, Set<String>>{};
    for (final path in files.keys) {
      if (!path.startsWith('$directory/')) continue;
      final parts = path.split('/');
      if (parts.length < 3) continue;
      final owner = owners[path] = parts[1];
      (members[owner] ??= {}).add(path);
    }
    for (final entry in members.entries) {
      final edges = paths[entry.key] = {};
      final queue = entry.value.toList();
      final previous = <String, String?>{for (final file in queue) file: null};
      for (var head = 0; head < queue.length; head++) {
        final file = queue[head];
        for (final target in files[file]!) {
          if (previous.containsKey(target)) continue;
          previous[target] = file;
          final to = owners[target];
          if (to == null) {
            queue.add(target);
          } else if (!edges.containsKey(to)) {
            // Breadth first from all members, so the diagnostic always
            // shows a shortest example, not a detour through a facade.
            final path = <String>[];
            for (String? step = target; step != null; step = previous[step]) {
              path.add(step);
            }
            edges[to] = path.reversed.toList();
          }
        }
      }
    }
  }

  final String directory;
  final paths = <String, Map<String, List<String>>>{};
  late final cycles = cyclesOf({
    for (final entry in paths.entries) entry.key: entry.value.keys.toSet(),
  });

  Iterable<String> get violations sync* {
    for (final group in cycles) {
      final examples = [
        for (final from in group)
          for (final edge in paths[from]!.entries)
            if (group.contains(edge.key)) edge.value.join(' -> '),
      ];
      yield 'Module cycle in $directory: ${group.join(", ")}\n  ${examples.join("\n  ")}';
    }
  }

  Map<String, Object> report() => {'paths': paths, 'cycles': cycles};
}
