LiveRecorder {
	*initClass {
		StartUp.add {
			CroneDefs.add(
				/*
				 Continuously records two mono inputs into two mono buffers. The write head
				 loops over the first `length` seconds, and keeps moving while frozen, so
				 it stays aligned with the sequencer when recording resumes.
				*/
				SynthDef("LiveRecorder", {
					arg inL, inR, // input buses
					bufL, bufR, // buffers to record to
					length=2.0, // part of the buffer in use, in seconds
					num_slices=16, // recording freezes and resumes on slice boundaries
					mono=0, // 1 records a mix of both inputs to both buffers
					freeze=0, // 1 stops recording at the next slice boundary
					t_sync=0, sync_pos=0, // moves write head to sync_pos (in seconds)
					stateBus; // control bus (3 channels), reports to SampleVoice; see below

					var numColumns = 64; // resolution of waveform in Lua
					var fadeTime = 0.005; // prevents clicks where recording freezes or resumes

					// SampleVoice considers the write head to be this much ahead (in seconds), so that
					// a trigger that coincides with a slice boundary is not affected by timing jitter
					var lookahead = 0.03;

					var frames = (length * SampleRate.ir).min(BufFrames.kr(bufL)).max(64).floor;
					var sliceFrames = frames / num_slices;
					var phase = Phasor.ar(t_sync, 1, 0, frames, sync_pos * SampleRate.ir);

					var sliceIndex = (phase / sliceFrames).floor;
					var sliceTrig = Changed.ar(sliceIndex) + Impulse.ar(0);
					var frozen = Latch.ar(K2A.ar(freeze), sliceTrig);
					var recLevel = Slew.ar(1 - frozen, 1 / fadeTime, 1 / fadeTime);

					// While frozen, existing audio is written back unmodified
					var bufs = [bufL, bufR];
					var stereoInput = [In.ar(inL), In.ar(inR)];
					var monoInput = stereoInput.sum * 0.5;
					var input = stereoInput.collect { |in| LinXFade2.ar(in, monoInput, Lag.kr(mono, 0.01) * 2 - 1) };
					var existing = bufs.collect { |buf| BufRd.ar(1, buf, phase, loop: 0, interpolation: 1) };
					var signal = (input * recLevel) + (existing * (1 - recLevel));

					// Report peak of each waveform column when write head has passed it. Delay1 is
					// needed because by the time of the trigger, both have moved on to the next column.
					var column = (phase * numColumns / frames).floor;
					var columnTrig = Changed.ar(column);
					var peaks = Peak.ar(signal, columnTrig);

					var aheadPhase = (A2K.kr(phase) + (lookahead * SampleRate.ir)).wrap(0, frames);
					var writeSliceStart = (aheadPhase / sliceFrames).floor * sliceFrames;

					bufs.do { |buf, i| BufWr.ar(signal[i], buf, phase, loop: 0) };

					SendReply.ar(columnTrig, '/live_peak', [Delay1.ar(column), Delay1.ar(peaks[0]), Delay1.ar(peaks[1])]);

					// 1. start of slice being recorded, in samples; -1 if not recording
					// 2. length of a slice, in samples
					// 3. length of all slices together, in samples
					Out.kr(stateBus, [
						Select.kr(A2K.kr(frozen) > 0, [writeSliceStart, -1]),
						sliceFrames,
						frames
					]);
				})
			)
		}
	}
}
