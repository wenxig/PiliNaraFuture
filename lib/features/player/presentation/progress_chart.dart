import 'package:collection/collection.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/control_button.dart';

const double desktopProgressHorizontalInset = 20.0;
const double desktopProgressBarHeight = 3.5;
const double desktopProgressHoverPadding = 10.0;
const double desktopProgressThumbRadius = 7.0;
const double desktopProgressInteractiveHeight =
    desktopProgressHoverPadding * 2 + desktopProgressBarHeight;
const double desktopProgressBarTopInset =
    desktopProgressHoverPadding + desktopProgressBarHeight;
const double desktopProgressDmChartOffset = desktopProgressBarTopInset - 4.25;
// 底部控制栏和进度条之间的基础留白。
const double desktopProgressBottomPadding = 7.0;
// 底部控制栏本身的高度。
const double desktopProgressControlHeight = PlayerControlButton.bottomTarget;
// 控制栏和进度条之间的内层间距。
const double desktopProgressInnerBottomPadding = 2.0;
// 进度条和 Hover 浮层（时间指示器和预览窗口）整体之间的额外间距。
const double desktopProgressOverlayGap = 9.0;
// 时间指示器距离底部的总偏移基准。
const double desktopProgressTimeIndicatorBottom =
    desktopProgressBottomPadding +
    desktopProgressControlHeight +
    desktopProgressInnerBottomPadding +
    desktopProgressInteractiveHeight +
    desktopProgressOverlayGap;
// 预览窗在时间指示器基准上再往上抬的距离。
const double desktopProgressSeekPreviewBottom =
    desktopProgressTimeIndicatorBottom + 40.0;

/// The progress tick and hover indicator change independently from the
/// immutable trend snapshot. Keep the chart subtree and its layer intact.
class ProgressChart extends StatefulWidget {
  const ProgressChart({
    super.key,
    required this.color,
    required this.trend,
    required this.hasChapters,
    this.offset = 0,
    this.fixedLayoutHeight = false,
  });
  final Color color;
  final List<double> trend;
  final bool hasChapters;
  final double offset;
  final bool fixedLayoutHeight;

  @override
  State<ProgressChart> createState() => _ProgressChartState();
}

class _ProgressChartState extends State<ProgressChart> {
  late Widget chart = _buildChart();
  @override
  void didUpdateWidget(ProgressChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.trend, oldWidget.trend) ||
        widget.color != oldWidget.color) {
      chart = _buildChart();
    }
  }

  Widget _buildChart() {
    final color = widget.color;
    final dmTrend = widget.trend;
    if (dmTrend.isEmpty || dmTrend.any((x) => !x.isFinite)) {
      return const SizedBox.shrink();
    }
    final max = dmTrend.max;
    if (max <= 0) return const SizedBox.shrink();
    return RepaintBoundary(
      child: LineChart(
        LineChartData(
          titlesData: const FlTitlesData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          minX: 0,
          maxX: dmTrend.length == 1 ? 1 : (dmTrend.length - 1).toDouble(),
          minY: 0,
          maxY: max,
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                dmTrend.length == 1 ? 2 : dmTrend.length,
                (index) => FlSpot(
                  index.toDouble(),
                  dmTrend.length == 1 ? dmTrend.first : dmTrend[index],
                ),
              ),
              isCurved: true,
              barWidth: 1,
              color: color,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: color.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
        duration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomMargin = (widget.hasChapters ? 19.25 : 4.25) + widget.offset;
    if (!widget.fixedLayoutHeight) {
      return IgnorePointer(
        child: Container(
          height: 12,
          margin: EdgeInsets.only(bottom: bottomMargin),
          child: chart,
        ),
      );
    }
    return IgnorePointer(
      child: SizedBox(
        height: 12,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: bottomMargin,
              child: SizedBox(
                height: 12,
                child: chart,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
