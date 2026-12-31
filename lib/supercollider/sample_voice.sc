Voice {
	var <params;
	*initClass {
		StartUp.add {
			var s = Server.default;
			CroneDefs.add(
				SynthDef("SampleVoice", {
					arg out, 
					drive = 0, // drive in dB, think of it as gain, except it's limited using tanh
					rate = 0, // playback rate
					bufnum=nil, // buffer assigned to voice
					loop=1,  // 0 for one-shot, 1 for looping playback
					loop_start=0.0, loop_end=0.0, // start/end pos in seconds
					t_trig=1, // if 1, triggers the voice; it will then be reset back to zero because it starts with t_. Defaults to 1, because assumed voice is created only when it should be triggered
					attack=0.01, decay=1.0, env_curve=(-4), env_level=1.0, // envelope
					enable_env=1, enable_lpg=0, 
					pan=0.0, // panning (-1 to 1)
					lpg_freq=20000, res=0.0,  // filter frequency and resonance, if LPG is enabled
					ampBus, envBus, // index of control buses that report amp and env levels
					live=0, // 1 if the buffer is being recorded to by LiveRecorder
					liveStateBus, // control bus with state of LiveRecorder
					level=1.0; // final output level 
					 
					// we toggle internally between two voices to prevent clicking; this is xfade time between them
					var xfadeTime = 0.05;

					 // Playback start pos in samples
					var start = loop_start  * BufSampleRate.kr(bufnum); 

					// Playback end pos in samples; if loop_end is set, use it; otherwise use entire buffer
					var end = Select.kr(
						loop_end > 0,
						[
							BufFrames.kr(bufnum),
							loop_end * BufSampleRate.kr(bufnum)
						]
					);
					var playback; // xfaded voice (between playback1 and playback2)

					// If live input is currently being recorded to the requested slice, play the previous
					// slice instead, to prevent the playback position from crossing the write head.
					var writeStart = In.kr(liveStateBus, 3)[0];
					var sliceFrames = In.kr(liveStateBus, 3)[1];
					var liveFrames = In.kr(liveStateBus, 3)[2];
					var isWriting = (live > 0) * (writeStart >= 0) * ((start - writeStart).abs < (sliceFrames / 2));
					var isFirstSlice = start < (sliceFrames / 2);
					var shift = isWriting * ((isFirstSlice * liveFrames) - sliceFrames);

					var intVoiceId = ToggleFF.kr(t_trig); // toggles each time voice is triggered
					
					// Split the incoming trigger into separate triggers for internal voice 1 and 2
					var t_1 = Select.kr(intVoiceId, [t_trig, 0]);
					var t_2 = Select.kr(intVoiceId, [0, t_trig]);

					/* 
					 When the voice is triggered, we need to capture the configured 
					 start and end position of that moment, so a ramp can be constructed for playback. 
					*/
					var start1 = Latch.kr(start + shift, t_1); // start/end are in samples
					var start2 = Latch.kr(start + shift, t_2);
					var end1 = Latch.kr(end + shift, t_1);
					var end2 = Latch.kr(end + shift, t_2);

					// Same goes for the buffer, so a note that's already playing isn't cut off when
					// switching between sample and live input. Impulse sets it when voice is created.
					var bufnum1 = Latch.kr(bufnum, t_1 + Impulse.kr(0));
					var bufnum2 = Latch.kr(bufnum, t_2 + Impulse.kr(0));

 					// Duration of selected section of buffer, in seconds
					var duration1 = (end1 - start1).abs / BufSampleRate.kr(bufnum1) / rate.abs;
					var duration2 = (end2 - start2).abs / BufSampleRate.kr(bufnum2) / rate.abs;

					// This is a fully open envelope for the duration of the section, 
					// only useful when the AR envelope is disabled
					var openEnv1 = Env.new([0, 1, 1, 0], [0, duration1 - 0.01, 0.01], \lin);
					var openEnv2 = Env.new([0, 1, 1, 0], [0, duration2 - 0.01, 0.01], \lin);

					// Ramps for buffer playback; from start pos to end pos in samples.
					var ramp1 = Phasor.ar(t_1, rate, start1, end1, resetPos: start1);
					var ramp2 = Phasor.ar(t_2, rate, start2, end2, resetPos: start2);
					
					// `crossfade` is used to fade between internal voice 1 and 2.
					// The value should be between -1 and 1 (voice 1 -> voice 2); intVoiceId is 0 or 1; 
					// So we can use Lag.ar() and some simple math to smoothly fade to the active voice
					var crossfade = -1 + Lag.ar(K2A.ar(intVoiceId*2), xfadeTime);

					// BufReads of each internal voice
					var playback1 = BufRd.ar(
						numChannels: 1,
						bufnum: bufnum1,
						phase: ramp1,
						loop: loop,
						interpolation: 4
					);
					var playback2 = BufRd.ar(
						numChannels: 1,
						bufnum: bufnum2,
						phase: ramp2,
						loop: loop,
						interpolation: 4
					);

					// AR env according to env settings
					// The extra 0 stage is so that a retrigger restarts the env at 0
					var percEnv1 = EnvGen.ar(Env.new([0, 0, env_level, 0], [0, attack, decay], env_curve), gate: t_1);
					var percEnv2 = EnvGen.ar(Env.new([0, 0, env_level, 0], [0, attack, decay], env_curve), gate: t_2);

					var amp; // for reporting amplitude

					playback1 = (playback1 * drive.dbamp).tanh * percEnv1 * EnvGen.ar(openEnv1, gate: t_1);
					playback1 = Select.ar(enable_lpg, [playback1, SVF.ar(playback1, percEnv1 * lpg_freq, res, 1.0, 0.0, 0.0)]);

					playback2 = (playback2 * drive.dbamp).tanh * percEnv2 * EnvGen.ar(openEnv2, gate: t_2);
					playback2 = Select.ar(enable_lpg, [playback2, SVF.ar(playback2, percEnv2 * lpg_freq, res, 1.0, 0.0, 0.0)]);

					playback = XFade2.ar(playback1, playback2, crossfade);
					playback = Pan2.ar(playback, pan);
					
					// Remove digital harshness; multiply output by VCA level
					playback = LPF.ar(playback, 10000, level);
					
					// Amplitude analysis
					amp =  Amplitude.kr(Mix.ar(playback), 0, 0.2);
					Out.kr(ampBus, amp);
					Out.kr(envBus, Select.kr(intVoiceId, [percEnv1, percEnv2]));
					
					// Final out
					Out.ar(out, playback);
				})
			)
		}
	}
}