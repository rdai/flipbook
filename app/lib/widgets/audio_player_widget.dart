import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

class AudioPlayerWidget extends StatefulWidget {
  final String assetPath;
  final bool autoPlay;
  final ValueNotifier<int> currentPageSignal;
  final int slideIndex;
  final VoidCallback? onPlay;

  const AudioPlayerWidget({
    super.key,
    required this.assetPath,
    required this.currentPageSignal,
    required this.slideIndex,
    this.autoPlay = false,
    this.onPlay,
  });

  @override
  State<AudioPlayerWidget> createState() => _AudioPlayerWidgetState();
}

class _AudioPlayerWidgetState extends State<AudioPlayerWidget> {
  final _player = AudioPlayer();
  PlayerState _state = PlayerState.stopped;
  bool _hasTrackedPlay = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _state = s);
    });
    widget.currentPageSignal.addListener(_onCurrentPageChanged);
  }

  void _onCurrentPageChanged() {
    if (!mounted) return;
    if (widget.currentPageSignal.value == widget.slideIndex) {
      if (widget.autoPlay) _play();
    } else {
      _player.stop();
    }
  }

  @override
  void didUpdateWidget(AudioPlayerWidget old) {
    super.didUpdateWidget(old);
    if (old.currentPageSignal != widget.currentPageSignal) {
      old.currentPageSignal.removeListener(_onCurrentPageChanged);
      widget.currentPageSignal.addListener(_onCurrentPageChanged);
    }
  }

  @override
  void dispose() {
    widget.currentPageSignal.removeListener(_onCurrentPageChanged);
    _player.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    if (!_hasTrackedPlay) {
      _hasTrackedPlay = true;
      widget.onPlay?.call();
    }
    await _player.play(UrlSource(widget.assetPath));
  }

  Future<void> _toggle() async {
    if (_state == PlayerState.playing) {
      await _player.pause();
    } else {
      await _play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _state == PlayerState.playing;
    return IconButton(
      iconSize: 48,
      icon: Icon(
        isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
        color: Colors.white,
      ),
      onPressed: _toggle,
    );
  }
}
