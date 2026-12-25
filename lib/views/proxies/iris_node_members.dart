import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';

typedef NodeMembers = ({
  List<Proxy> nodes,
  List<Proxy> relays,
  List<Proxy> policies,
});

NodeMembers classifyNodeMembers(
  Iterable<Proxy> members,
  Set<String> groups,
  bool Function(String) isBuiltin,
) {
  final result = (nodes: <Proxy>[], relays: <Proxy>[], policies: <Proxy>[]);
  for (final proxy in members) {
    if (isBuiltin(proxy.name)) {
      result.policies.add(proxy);
    } else if (groups.contains(proxy.name) ||
        GroupTypeExtension.getGroupType(proxy.type) != null) {
      result.relays.add(proxy);
    } else {
      result.nodes.add(proxy);
    }
  }
  return result;
}
