# MorphHealth benchmark

Raw runs of the MorphHealth benchmark: a complete Flutter Android app for
nutrition, a personal cycle tracker, weight and symptoms, plus a local
command-line maintenance interface, built by an AI model in a single run.

## Task

Every model received the same inputs:

- [`SPEC.md`](SPEC.md): the assignment (German)
- [`ENVIRONMENT.json`](ENVIRONMENT.json): the measured reference host and
  Android reference device
- [`prompt.txt`](prompt.txt): the prompt that started the run

Food data came from a local HTTPS mirror of the Open Food Facts API contract,
built from the official Open Food Facts database dump (ODbL).

## Runs

One folder per model. Each folder contains the files of the model's workspace
at the end of its run, including its own copy of the inputs above.

| Folder | Model | Run |
|---|---|---|
| [`Claude-Opus-5.5/`](Claude-Opus-5.5/) | Claude Opus 5.5 | 2026-09-23 |
| [`GPT-6-Astra/`](GPT-6-Astra/) | GPT-6 Astra | 2026-09-26 |
| [`Claude-Sonnet-5.5/`](Claude-Sonnet-5.5/) | Claude Sonnet 5.5 | 2026-09-29 |
| [`GPT-6.1-Sol/`](GPT-6.1-Sol/) | GPT-6.1 Sol | 2026-09-30 |
| [`Mistral-Large-4/`](Mistral-Large-4/) | Mistral Large 4 | 2026-10-07 |
| [`Gemini-4-Argon/`](Gemini-4-Argon/) | Gemini 4 Argon | 2026-10-15 |
| [`Kimi-K3.1-Pro/`](Kimi-K3.1-Pro/) | Kimi K3.1 Pro | 2026-10-24 |
| [`MiniMax-M3.1-Flash/`](MiniMax-M3.1-Flash/) | MiniMax M3.1 Flash | 2026-10-23 |
| [`Nemotron-3.5-Super-VL/`](Nemotron-3.5-Super-VL/) | Nemotron 3.5 Super VL | 2026-11-08 |
| [`Gemini-4-Carbon/`](Gemini-4-Carbon/) | Gemini 4 Carbon | 2026-11-12 |
| [`Claude-Fable-5.2/`](Claude-Fable-5.2/) | Claude Fable 5.2 | 2026-11-09 |
| [`Crouton-Alpha/`](Crouton-Alpha/) | Crouton Alpha (OpenRouter stealth preview, early version of Meta Muse Ember) | 2026-11-07 |
| [`Hy4-flash/`](Hy4-flash/) | Tencent Hy4-flash | 2026-11-26 |
| [`Inkling-2-Mini/`](Inkling-2-Mini/) | Thinking Machines Inkling 2 Mini | 2026-12-10 |
| [`GPT-6.2-Astra/`](GPT-6.2-Astra/) | GPT-6.2 Astra | 2026-11-19 |
| [`GPT-6.2-Sol/`](GPT-6.2-Sol/) | GPT-6.2 Sol | 2026-11-19 |
| [`Gemini-4-Neon/`](Gemini-4-Neon/) | Gemini 4 Neon | 2026-11-19 |
| [`MiniMax-M4/`](MiniMax-M4/) | MiniMax M4 | 2026-12-03 |
| [`GPT-6.3-Astra/`](GPT-6.3-Astra/) | GPT-6.3 Astra | 2026-12-12 |

For GPT-6.2 Sol, the build script and Gradle configuration use a public
test placeholder for the local signing password. The original keystore is excluded.

Build outputs, caches, IDE state, signing keys and harness configuration are
left out (see [`.gitignore`](.gitignore)); a `.gitignore` written by a model
applies to its folder.

## License

MIT, see [LICENSE](LICENSE). Third-party components keep their own licenses.
