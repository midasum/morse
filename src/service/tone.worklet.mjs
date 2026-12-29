// The thread of the sound. It holds the state, and nothing else: the two
// functions of Synth do the work.
import { next, render, start } from "../domain/Synth.res.mjs";

class Tone extends AudioWorkletProcessor {
  state = start;

  constructor() {
    super();
    this.port.onmessage = ({ data }) => {
      this.state = next(this.state, data, currentTime);
    };
  }

  process(_, [output]) {
    const [state, samples] = render(this.state, currentFrame, sampleRate, output[0].length);
    this.state = state;
    for (const channel of output) channel.set(samples);
    return true;
  }
}

registerProcessor("tone", Tone);
