import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

class AudioPlayerWidget extends StatefulWidget {
  final String assetPath;
  final bool autoPlay;
  final ValueNotifier<int>? stopSignal;
  final VoidCallback? onPlay;

  const AudioPlayerWidget({
    super.key,
    required this.assetPath,
    this.autoPlay = false,
    this.stopSignal,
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
    widget.stopSignal?.addListener(_onStopSignal);
    if (widget.autoPlay) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _play());
    }
  }

  void _onStopSignal() => _player.stop();

  @override
  void didUpdateWidget(AudioPlayerWidget old) {
    super.didUpdateWidget(old);
    if (old.assetPath != widget.assetPath) {
      _hasTrackedPlay = false;
      _player.stop();
      if (widget.autoPlay) _play();
    }
  }

  @override
  void dispose() {
    widget.stopSignal?.removeListener(_onStopSignal);
    _player.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    if (!_hasTrackedPlay) {
      _hasTrackedPlay = true;
      widget.onPlay?.call();
    }
    await _player.play(AssetSource(
      widget.assetPath.replaceFirst('assets/', ''),
    ));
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
