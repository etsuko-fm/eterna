Engine_Eterna : CroneEngine {
  // Audio buses
  var lowpassBus, highpassBus, echoBus, bassMonoBus, compBus;

  // SynthDefs
  var voices, lpfSynth, hpfSynth, master, echoSynth, bassMono;

  // Control buses
  var ampBuses, envBuses, preCompControlBuses, postCompControlBuses, postGainBuses, masterOutControlBuses;
  var oscServer;

  // Buffers
  var bufAmp, waveformBufs, buffers;

  // Live input
  var liveBuffers, liveRecorder, liveStateBus, livePeakFunc;

  *new { arg context, doneCallback;
    ^super.new(context, doneCallback);
  }

  alloc {
    var s = Server.default;

    // For file loading
    var file, numChannels, f;

    // For normalizing user sample
    var peakL, peakR, normalizeFactor, maxAmp;

    var historyLength = 16;
    var amp_history = Array.fill(2, {|n| Int8Array.fill(historyLength, 0)});
    var voiceParams;

    var lpfParams = Dictionary.newFrom([\freq, 1000, \res, 0.1, \dry, 0]);
    var hpfParams = Dictionary.newFrom([\freq, 10000, \res, 0.1, \dry, 0]);

    // Map echo names to corresponding SynthDef
    var echoMap = (
      MIST: "MistEcho",
      DUB: "DubEcho"
    );
    var currentEcho;

    var echoParams = Dictionary.newFrom([\wet, 0.5, \feedback, 0.7, \time, 0.1]);
    
    // helper function for adding engine command for any float param of a voice
    var voiceCommands = [
      "attack",
      "decay",
      "drive",
      "pan",
      "loop_start",
      "loop_end",
      "level",
      "env_level",
      "env_curve",
      "rate",
      "lpg_freq",
    ];

    // For communicating to Lua whether user sample has been loaded
    var isBufferLoaded = Array.fill(6, {|i| false });

    // which channel of the wav is assigned to which voice
    var voiceChannels = Array.fill(6, {|i| nil});

    // Whether voices play live input or the loaded file
    var isLive = false;

    // Number of live input channels that are divided over the voices (1 = mono, 2 = stereo)
    var numLiveChannels = 2;

    var getVoiceBuffer;
    var setVoiceParam;
    var setVoiceChannel;
    var updateBuffer;

    voices = Array.fill(6, {|i| nil});
    buffers = Array.fill(6, {|i| nil});

    // For communicating to Lua (beyond the polling system)
    oscServer = NetAddr("localhost", 10111);

    // Buses for audio routing
    lowpassBus = Bus.audio(context.server, 2);
    highpassBus = Bus.audio(context.server, 2);
    echoBus = Bus.audio(context.server, 2);
    bassMonoBus = Bus.audio(context.server, 2);
    compBus = Bus.audio(context.server, 2);

    // Control bus for reporting voice amplitude
    ampBuses = Array.fill(6, { Bus.control(s, 1) });

    // Control bus for reporting voice envelope position
    envBuses = Array.fill(6, { Bus.control(s, 1) });

    // Control buses for reporting master amplitude (pre/post-comp)
    preCompControlBuses = Array.fill(2, { Bus.control(s, 1) });
    postGainBuses = Array.fill(2, { Bus.control(s, 1) });
    postCompControlBuses = Array.fill(2, { Bus.control(s, 1) });
    masterOutControlBuses = Array.fill(2, { Bus.control(s, 1) });

    liveStateBus = Bus.control(s, 3);

    voiceParams = Array.fill(6, { |i|
      Dictionary.newFrom(
      [
        \attack, 0.05,
        \decay, 4.0,
        \pan, 0.0,
        \drive, 1.0,
        \loop_start, 0.0,
        \loop_end, 4.0,
        \level, 1.0,
        \env_level, 1.0,
        \env_curve, 0,
        \rate, 1.0,
        \lpg_freq, 20000,
        \enable_lpg, 0,
        \ampBus, ampBuses[i].index,
        \envBus, envBuses[i].index,
        \live, 0,
        \liveStateBus, liveStateBus.index,
        \out, lowpassBus,
        \bufnum, nil, 
      ])
    });

    // Ensure all buses have been created
    context.server.sync;
    "All audio and control buses created".postln;
    
    // Setup routing chain
    lpfSynth = Synth.new("ESVF", target:context.xg, args: [\in, lowpassBus, \out, highpassBus, \filter_type, 1]);
    hpfSynth = Synth.after(lpfSynth, "ESVF", args: [\in, highpassBus, \out, echoBus, \filter_type, 0]);
    echoSynth = Synth.after(hpfSynth, "DubEcho", args: [\in, echoBus, \out, bassMonoBus]);
    bassMono = Synth.after(echoSynth, "BassMono", args: [\in, bassMonoBus, \out, compBus]);
    master = Synth.after(bassMono, "Master", args: [
      \in, compBus, 
      \ampbuf, bufAmp,
      \preControlBusL, preCompControlBuses[0].index, 
      \preControlBusR, preCompControlBuses[1].index, 
      \postCompControlBusL, postCompControlBuses[0].index, 
      \postCompControlBusR, postCompControlBuses[1].index, 
      \masterOutControlBusL, masterOutControlBuses[0].index,
      \masterOutControlBusR, masterOutControlBuses[1].index,
      \postGainBusL, postGainBuses[0].index, 
      \postGainBusR, postGainBuses[1].index, 
      \out, 0
    ]);

    // Paused until live input is selected; its buffers are set by live_allocate. Comes before the voices in the order of execution.
    liveRecorder = Synth.newPaused("LiveRecorder", [
      \inL, context.in_b[0].index,
      \inR, context.in_b[1].index,
      \stateBus, liveStateBus.index,
    ], context.xg, \addToHead);

    context.server.sync;
    "Audio routing setup completed".postln;

    // Forward peaks of recorded live input, for visualization
    livePeakFunc = OSCFunc({ |msg|
      oscServer.sendMsg('/live_peak', msg[3].asInteger, msg[4], msg[5]);
    }, '/live_peak', s.addr);

    // Receive amplitude batches for visualization
    OSCFunc({ |msg|
        2.do { |n| 
          var val = msg[3+n]; // arg 3 & 4 are channel left/right samples
          amp_history[n].pop; // remove oldest value
          // Make value positive and between 0 and 127
          amp_history[n] = amp_history[n].insert(0, (val * 127).round.asInteger);
        };
    }, '/amp');
    
  	this.addCommand("load_channel_to_buffer","sii", {
      arg msg;
      var numFrames;

      // Path to audio file
      var path = msg[1].asString;

      // Channel of audio file to load
      var channel = msg[2].asInteger;

      // Index of bufferArray channel should be loaded to
      var bufferIndex = msg[3].asInteger;

      var r = Routine {
        |in|
        var ready;
        var elapsed = 0;
        var timeout = 10;
        var exit = false;
        var file;
        var sampleRate;
        (path + ": channel" + channel + "-> buffer" + bufferIndex).postln;
        isBufferLoaded[bufferIndex] = false;
        ("Buffer" + bufferIndex + "marked as not loaded").postln;
        // Free buffer
        if (buffers[bufferIndex].notNil) {
            buffers[bufferIndex].free;
            buffers[bufferIndex] = nil;
        };
        
        // Get file metadata
        file = SoundFile.new;
        file.openRead(path);
        numFrames = file.numFrames.min(2**24);
        file.close;
        file.free;
        ready = false;
        

        // Allocate buffer
        buffers[bufferIndex] = Buffer.alloc(context.server, numFrames, numChannels: 1);
        ("Buffer" + bufferIndex + "allocated with" + buffers[bufferIndex].numFrames + "frames").postln;
        context.server.sync;

        buffers[bufferIndex].readChannel(path, 0, numFrames, channels: [channel], action: {
          ("Loaded channel" + channel + "to buffer" + bufferIndex).postln;
          oscServer.sendBundle(0, ['/duration', buffers[bufferIndex].duration]);
          ready = true;
        });

        while {ready.not && exit.not} {
          (0.5).wait;
          elapsed = elapsed + 0.5;
          if (elapsed > timeout) {
            exit = true;
          } {
            ("Time elapsed for buffer " + bufferIndex + "..." + elapsed ++ "/" ++ timeout).postln;
          };
        };

        if (ready) {
          isBufferLoaded[bufferIndex] = true;
          ("Buffer" + bufferIndex + "marked as loaded").postln;
          oscServer.sendBundle(0, ['/file_load_result', true, path, channel, bufferIndex]);
        } {
          ("Operation timed out for buffer" + bufferIndex ++ ", channel" + channel).postln;
          oscServer.sendBundle(0, ['/file_load_result', false, path, channel, bufferIndex]);
        };
      }.play;
    });

    this.addCommand("clear_buffer", "i", { |msg| 
      var index = msg[1].asInteger;
      if (buffers[index].notNil) {
        buffers[index].free;
        buffers[index] = nil;
        ("buffer" + index + "cleared").postln;
      } {
        ("buffer" + index + "requested to be cleared, but was already empty").postln;
      };
    });

    this.addCommand("flush", "", { |msg| 
      voices.do {|voice|voice.free};
      "all voices flushed".postln;
    });

  	this.addCommand("normalize", "i", { |msg|
      var index = msg[1].asInteger;
      var r = Routine {
        if (buffers[index].notNil) {
          buffers[index].normalize();
          context.server.sync;
          oscServer.sendBundle(0, ['/normalized', index]);
        };
      }.play;
    });

    this.addCommand("get_waveform", "ii", { |msg|
      var idx = msg[1].asInteger;
      var points = msg[2].asInteger; // number of waveform points
      var factor = buffers[idx].numFrames / points;
      var next;
      // 2D array with one waveform array per index
      var int8waveform = Int8Array.fill(points, {|i| 0});
      var waveform = Array.fill(points, {|i| 0.0});
      
      // Function to retrieve a single buffer sample and store it in waveform array
      var next_sample = { |buf, buf_idx, n, factor, total| 
        buf.getn(n*factor, 1, action: { |result|
          var rawval = result.maxItem; // take highest out of 96 samples at requested point (2ms)

          // Positive or negative is irrelevant for waveform
          waveform[n] = (rawval.abs*127).floor.asInteger;
          if (n < (total-1)) {
            next_sample.(buf, buf_idx, n+1, factor, total)
          } { 
            // waveform ready; scale so max is 127 
            //  (graphical choice, would not reflect a very silent waveform)
            //  TODO: leave this to lua
            waveform = waveform * (127 / waveform.maxItem);
            // remap to int8
            waveform.size.do { |i| int8waveform[i] = waveform[i].floor.asInteger};
            // send to client
            oscServer.sendBundle(0, ['/waveform', int8waveform, buf_idx]);
            "waveform sent".postln;
          };
        });
      };

      if (buffers[idx].notNil) {
        // Generate new buffer with only as many samples as the required
        // number of points in the waveform, by downsampling the original buffer
        ("Generating waveform of" + points + "points for buffer"+idx).postln;
        next_sample.(buffers[idx], idx, 0, factor, points);
      } {
        ("Skipped waveform for empty buffer" + idx).postln;
      };

    });

    setVoiceParam = { |voice, param, val|
        // Helper method for configuring a parameter of a SampleVoice synthdef. If the voice
        // exists, it should be updated; and it should always be stored in case the synthdef
        // instance is later (re)created.
        if (voices[voice].isPlaying) {
            // if voice exists, set directly
            voices[voice].set(param.asSymbol, val);
        };
        // store value for when voice is recreated
        voiceParams[voice].put(param.asSymbol, val);
    };

    getVoiceBuffer = { |voice|
        // Returns the buffer a voice should play, or nil if there's none
        if (isLive) {
            // when mono, both buffers contain the same signal
            liveBuffers !? { liveBuffers[voice % numLiveChannels] };
        } {
            voiceChannels[voice] !? { |channel| buffers[channel] };
        };
    };

    updateBuffer = { |voice|
        // Configures a SampleVoice instance with the buffer it should play
        var buffer = getVoiceBuffer.(voice);
        ("Updating buffer for voice" + voice + ": set to" + buffer).postln;
        if (buffer.notNil) { setVoiceParam.(voice, \bufnum, buffer) };
    };

    voiceCommands.do { |param|
      // Concise way to create commands for all voice parameters that take a voice index and some value
      // Only valid for parameters that are configured directly on the SampleVoice from lua side
      this.addCommand("voice_"++param, "if", { |msg|
        var voice = msg[1].asInteger;
        var val = msg[2];
        setVoiceParam.(voice, param, val);
      });
    };

    setVoiceChannel = { |voice, channel|
        // Helper method to convert a channel index to a buffer index, and assign it to a SampleVoice instance
        // bufferIdx is fixed (0-5), bufnum can be variable, assigned by server
        ("Assigned voice" + voice + "to channel" + channel).postln;
        voiceChannels[voice] = channel;
        updateBuffer.(voice);
    };

    this.addCommand("voice_channel", "ii", { |msg|
        var voice = msg[1].asInteger;
        var channel = msg[2].asInteger;
        setVoiceChannel.(voice, channel);
    });

    this.addCommand("voice_enable_lpg", "ii", { |msg|
        var idx = msg[1].asInteger; // voice index
        var val = msg[2].asInteger; // 0 or 1
        if (voices[idx].isPlaying) {
          // if voice exists, set directly
          voices[idx].set(\enable_lpg, val);
        };
        // store value for when voice is recreated
        voiceParams[idx].put(\enable_lpg, val);
    });

    this.addCommand("voice_trigger", "i", { 
      arg msg;
      var voiceIndex = msg[1]; // voice index
      var channel = voiceChannels[voiceIndex];
      if (isLive.not && channel.isNil) {
        ("No channel assigned to voice" + voiceIndex).postln;
      }
      {
        if (if (isLive) { liveBuffers.notNil } { isBufferLoaded[channel] }) {
          if (voices[voiceIndex].isPlaying) {
            voices[voiceIndex].set(\t_trig, 1);
          } {
            // If the voice does not exist yet, assign the current buffer to the voice.
            // As voices are flushed before a file load, this ensures the correct buffer is assigned to the voice
            updateBuffer.(voiceIndex);
            // Create voice if doesn't exist (on-load script, after sample change)
            voices[voiceIndex] = Synth.before(lpfSynth, "SampleVoice", voiceParams[voiceIndex].asPairs);
            voices[voiceIndex].onFree { 
                voices[voiceIndex] = nil;
            };
          };
        } { 
          "buffer still loading, trigger skipped...".postln;
        };
      }
    });

    // Commands for live input
    this.addCommand("live_allocate", "f", { |msg|
      // Allocates buffers for live input, for a maximum length in seconds. Required before live
      // input can be used. They're separate from the other buffers, so a loaded file remains available.
      liveBuffers.do(_.free);
      liveBuffers = Array.fill(2, { Buffer.alloc(s, s.sampleRate * msg[1], 1) });
      liveRecorder.set(\bufL, liveBuffers[0], \bufR, liveBuffers[1]);
      if (isLive) {
        liveRecorder.run(true);
        6.do { |voice| updateBuffer.(voice) };
      };
    });
    this.addCommand("live_channels", "i", { |msg|
      // Lets all voices play the loaded file (0), or live input in mono (1) or stereo (2),
      // starting from their next trigger
      var numChannels = msg[1].asInteger.clip(0, 2);
      isLive = numChannels > 0;
      if (isLive) {
        numLiveChannels = numChannels;
        liveRecorder.set(\mono, (numChannels == 1).binaryValue);
      };
      liveRecorder.run(isLive && liveBuffers.notNil);
      6.do { |voice|
        setVoiceParam.(voice, \live, isLive.binaryValue);
        updateBuffer.(voice);
      };
    });
    this.addCommand("live_freeze", "i", { |msg| liveRecorder.set(\freeze, msg[1]); });
    this.addCommand("live_length", "f", { |msg| liveRecorder.set(\length, msg[1]); }); // in seconds
    this.addCommand("live_num_slices", "i", { |msg| liveRecorder.set(\num_slices, msg[1]); });
    this.addCommand("live_sync", "f", { |msg|
      // Moves write head to a position in seconds
      liveRecorder.set(\sync_pos, msg[1], \t_sync, 1);
    });

    // Commands for LPF
    lpfParams.keysDo({|key| 
      this.addCommand("lpf_" ++ key.asString, "f", { |msg|
        var val = msg[1];
        lpfSynth.set(key.asSymbol, val);
        lpfParams.put(key.asSymbol, val);
      });
    });

    // Commands for HPF
    hpfParams.keysDo({|key| 
      this.addCommand("hpf_" ++ key.asString, "f", { |msg|
        var val = msg[1];
        hpfSynth.set(key.asSymbol, val);
        hpfParams.put(key.asSymbol, val);
      });
    });

    // Commands for echo
    echoParams.keysDo({|key| 
      this.addCommand("echo_" ++ key.asString, "f", { |msg|
        var val = msg[1];
        echoSynth.set(key.asSymbol, val);
        echoParams.put(key.asSymbol, val);
      });
    });

    this.addCommand("echo_style", "s",    { arg msg; 
      var name = msg[1];
      if(currentEcho != name) {
        var synthDefName = echoMap[name];
        if (synthDefName.notNil) {
          echoSynth.free;
          currentEcho = name;
          echoSynth = Synth.after(hpfSynth, synthDefName, args: [\in, echoBus, \out, bassMonoBus, \t_trig, 1] ++ echoParams.asPairs);
          ("Switched to " ++ name ++ " echo").postln;
        };
      }
    });

    // Commands for bass mono
    this.addCommand("bass_mono_freq", "f", { arg msg; bassMono.set(\freq, msg[1]); });

    // Commands for master track
    this.addCommand("comp_drive", "f", { arg msg; master.set(\drive, msg[1].dbamp); }); // arrives in decibel, converted to linear
    this.addCommand("comp_ratio", "f", { arg msg; master.set(\ratio, msg[1]); });
    this.addCommand("comp_threshold", "f", { arg msg; master.set(\threshold, msg[1]); });
    this.addCommand("comp_out_level", "f", { arg msg; 
      // convert -60dB or lower to mute
      if (msg[1] <= -60) {master.set(\out_level, 0) } {master.set(\out_level, msg[1].dbamp)};
    }); // arrives in decibel, converted to linear

    // Commands for visualization
    this.addCommand("metering_rate", "i", {  arg msg; 
      master.set(\metering_rate, msg[1]);
    });

    this.addCommand("request_amp_history", "", { 
      arg msg; 
      // TODO: could be a poll
      oscServer.sendBundle(0, ['/amp_history', amp_history[0], amp_history[1]]);
    });

    this.addCommand("ping", "", { |msg| 
      if (s.serverRunning) {
        oscServer.sendBundle(0, ['/pong']);
      } {
        "SC server not running".postln;
      };
    });

    this.addPoll(\pre_comp_left, { preCompControlBuses[0].getSynchronous });
    this.addPoll(\pre_comp_right, { preCompControlBuses[1].getSynchronous });

    this.addPoll(\post_comp_left, { postCompControlBuses[0].getSynchronous });
    this.addPoll(\post_comp_right, { postCompControlBuses[1].getSynchronous });

    this.addPoll(\post_gain_left, { postGainBuses[0].getSynchronous });
    this.addPoll(\post_gain_right, { postGainBuses[1].getSynchronous });

    this.addPoll(\master_left, { masterOutControlBuses[0].getSynchronous });
    this.addPoll(\master_right, { masterOutControlBuses[1].getSynchronous });

    6.do { |idx|
        this.addPoll(("voice" ++ (idx+1) ++ "amp").asSymbol, { ampBuses[idx].getSynchronous });
        this.addPoll(("voice" ++ (idx+1) ++ "env").asSymbol, { envBuses[idx].getSynchronous });
    };
  }
  
  free {
    "Freeing up Eterna".postln;
    buffers.do(_.free);
    buffers.free;

    livePeakFunc.free;
    liveRecorder.free;
    liveBuffers.do(_.free);
    liveStateBus.free;

    // Audio buses
    "Freeing up audio buses".postln;
    lowpassBus.free;
    highpassBus.free;
    bassMonoBus.free;
    compBus.free;
    echoBus.free;

    // SynthDefs
    "Freeing up SynthDefs".postln;
    voices.do(_.free);
    voices.free;
    lpfSynth.free;
    hpfSynth.free;
    echoSynth.free;
    bassMono.free;
    master.free;
    
    "Freeing up control buses".postln;
    ampBuses.do(_.free(true));
    ampBuses.free;
    // free & clear; clear prevents value sticking after reloading script
    envBuses.do(_.free(true)); 
    envBuses.free;

    // Control buses
    preCompControlBuses.do(_.free);
    preCompControlBuses.free;
    postCompControlBuses.do(_.free);
    postCompControlBuses.free;
    postGainBuses.do(_.free);
    postGainBuses.free;
    masterOutControlBuses.do(_.free);
    masterOutControlBuses.free;
    
    "Freeing up OSC server".postln;
    oscServer.free;
  }
}