"""Decode the shipped cues, inspect loop joins and audition a two-cycle mix."""
from pathlib import Path
import subprocess
import numpy as np

rate = 24000
tracks = {}
for path in sorted(Path("audio").glob("*.ogg")):
    audio = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(path),
                                     "-f", "f32le", "-ac", "2", "-ar", str(rate), "-"])
    pcm = np.frombuffer(audio, dtype="<f4").reshape((-1, 2))
    assert .01 < np.abs(pcm).max() < .4, path
    if path.stem not in ("victory", "defeat"):
        join = np.abs(pcm[0]-pcm[-1]).max()
        assert join < .02, (path,join)
        if path.stem not in ("crickets", "birds", "river"):
            assert abs(len(pcm)-1024000) < 240, path
        print(path.stem, "join", round(float(join), 5))
    tracks[path.stem] = pcm


def render(seconds, transitions, path):
    path.parent.mkdir(exist_ok=True)
    cmd = ["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(rate),
           "-ac", "2", "-i", "-", "-codec:a", "libmp3lame", "-b:a", "128k", str(path)]
    peak, quietest = 0., 1.
    with subprocess.Popen(cmd, stdin=subprocess.PIPE) as encoder:
        for second in range(seconds):
            index = second*rate + np.arange(rate)
            def loop(key):
                pcm = tracks[key]
                return pcm[index % len(pcm)]

            t = index[:,None]/rate
            night = np.clip(np.minimum((t%300-180)/20,(300-t%300)/20),0,1)
            mix = loop("birds")*(1-night) + loop("crickets")*night + .5*loop("river")
            at = max(i for i, (start, _) in enumerate(transitions) if start<=second)
            start, cue = transitions[at]
            prev = transitions[max(0,at-1)][1]
            blend = np.clip((t-start)/1.6,0,1)
            mix += loop(prev)*(1-blend) + loop(cue)*blend
            peak = max(peak,np.abs(mix).max())
            quietest = min(quietest,np.sqrt(np.mean(mix**2)))
            encoder.stdin.write(mix.astype("<f4").tobytes())
        encoder.stdin.close()
        assert encoder.wait()==0
    assert peak < 1 and quietest > .001
    print(path, "peak",peak,"lowest one-second RMS",quietest)


render(600, [(0,"menu"),(12,"day"),(87,"battle"),(98,"day"),(190,"night"),
             (260,"battle"),(290,"day"),(346,"crown"),(405,"final"),(425,"battle"),
             (432,"day"),(490,"night"),(590,"menu")],Path("build/two-cycles.mp3"))
render(64, [(0,"menu"),(11,"day"),(19,"night"),(29,"battle"),(39,"crown"),
            (46,"final"),(54,"victory")],Path("build/Valley.mp3"))
