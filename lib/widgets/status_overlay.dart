import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StatusOverlay extends StatelessWidget {
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;

  const StatusOverlay({
    super.key,
    required this.isLoading,
    this.errorMessage,
    this.onRetry,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLoading && errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(32),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoading) ...[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Analyzing your product...',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This may take 10-30 seconds',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (errorMessage != null) ...[
                  Icon(
                    Icons.error,
                    color: Theme.of(context).colorScheme.error,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Analysis Failed',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    errorMessage!,
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onRetry != null)
                        ElevatedButton(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            onRetry!();
                          },
                          child: const Text('Retry'),
                        ),
                      if (onRetry != null && onDismiss != null)
                        const SizedBox(width: 16),
                      if (onDismiss != null)
                        OutlinedButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            onDismiss!();
                          },
                          child: const Text('Dismiss'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Skeleton Loading Components for Optimistic UI
class SkeletonLoader extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  const SkeletonLoader({
    super.key,
    this.width,
    required this.height,
    this.borderRadius,
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(_animation.value * 0.3),
            borderRadius: widget.borderRadius ?? BorderRadius.circular(4),
          ),
        );
      },
    );
  }
}

class SkeletonHealthRing extends StatefulWidget {
  const SkeletonHealthRing({super.key});

  @override
  State<SkeletonHealthRing> createState() => _SkeletonHealthRingState();
}

class _SkeletonHealthRingState extends State<SkeletonHealthRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            width: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Pulsing ring
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return SizedBox(
                      height: 180,
                      width: 180,
                      child: CircularProgressIndicator(
                        value: null,
                        strokeWidth: 15,
                        color: Colors.grey.withOpacity(0.3),
                      ),
                    );
                  },
                ),
                // Skeleton score display
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SkeletonLoader(
                      width: 60,
                      height: 40,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 8),
                    SkeletonLoader(
                      width: 40,
                      height: 20,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 4),
                    SkeletonLoader(
                      width: 80,
                      height: 16,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SkeletonLoader(
            width: 250,
            height: 16,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 8),
          SkeletonLoader(
            width: 150,
            height: 14,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}

class SkeletonCard extends StatelessWidget {
  final double? height;
  final List<double> lineWidths;

  const SkeletonCard({
    super.key,
    this.height,
    this.lineWidths = const [0.9, 0.7, 0.8],
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonLoader(
              width: MediaQuery.of(context).size.width * 0.6,
              height: 20,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 12),
            ...lineWidths.map((width) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: SkeletonLoader(
                width: MediaQuery.of(context).size.width * width,
                height: 14,
                borderRadius: BorderRadius.circular(4),
              ),
            )),
          ],
        ),
      ),
    );
  }
}

class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8.0),
      child: ListTile(
        leading: SkeletonLoader(
          width: 24,
          height: 24,
          borderRadius: BorderRadius.circular(12),
        ),
        title: SkeletonLoader(
          width: MediaQuery.of(context).size.width * 0.4,
          height: 16,
          borderRadius: BorderRadius.circular(4),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            SkeletonLoader(
              width: MediaQuery.of(context).size.width * 0.7,
              height: 14,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 4),
            SkeletonLoader(
              width: MediaQuery.of(context).size.width * 0.5,
              height: 12,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
        trailing: SkeletonLoader(
          width: 40,
          height: 40,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

class AnimatedStatusOverlay extends StatefulWidget {
  final String message;
  final bool isLoading;
  final bool isSuccess;
  final VoidCallback? onDismiss;

  const AnimatedStatusOverlay({
    Key? key,
    required this.message,
    this.isLoading = false,
    this.isSuccess = false,
    this.onDismiss,
  }) : super(key: key);

  @override
  State<AnimatedStatusOverlay> createState() => _AnimatedStatusOverlayState();
}

class _AnimatedStatusOverlayState extends State<AnimatedStatusOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onDismiss,
      child: FadeTransition(
        opacity: _animation,
        child: Container(
          color: Colors.black54,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(8.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10.0,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.isLoading)
                    const CircularProgressIndicator()
                  else if (widget.isSuccess)
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 48.0,
                    )
                  else
                    const Icon(
                      Icons.error,
                      color: Colors.red,
                      size: 48.0,
                    ),
                  const SizedBox(height: 16.0),
                  Text(
                    widget.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16.0),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
} 