import 'package:html/dom.dart' as html;
import 'package:html/parser.dart' as html;
import 'package:xml/xml.dart';
import 'package:xml/xpath.dart';

abstract final class RuleXPath {
  static XmlDocument parseHtml(String source) {
    final builder = XmlBuilder();
    void append(html.Node node) {
      if (node is html.Element) {
        builder.element(
          node.localName!,
          nest: () {
            for (final attr in node.attributes.entries) {
              builder.attribute(attr.key.toString(), attr.value);
            }
            node.nodes.forEach(append);
          },
        );
      } else if (node is html.Text) {
        builder.text(node.data);
      }
    }

    append(html.parse(source).documentElement!);
    return builder.buildDocument();
  }

  static List<XmlNode> elements(XmlNode node, String path) {
    // Kazumi evaluates a leading slash relative to each selected card or road.
    final expression = node is XmlElement && path.startsWith('/')
        ? '.$path'
        : path;
    // xml 6.6.1 marks both public XPath evaluators as experimental.
    // ignore: experimental_member_use
    return node.xpath(expression).toList();
  }

  static List<String> values(XmlNode node, String path, {bool link = true}) => [
    for (final match in elements(node, path))
      (link && match is XmlElement
              ? match.getAttribute('href') ?? match.innerText
              : match.value ?? match.innerText)
          .trim(),
  ];
}
