# Engineering notes

## Data flow

Core modules run under Lua 5.1. Run `lua tests/core.lua`, `lua tests/adapter.lua`, `lua tests/test_speech.lua` and `lua tests/timing_regression.lua` (or use LuaJIT) from the source root. Frames include both endpoints, indexed 0 through n. Each row contains normalized A, I, U, E, O, lip closure and lip-to-teeth contact. Explicit times are in seconds.

| Module | Interface | Responsibilities |
| --- | --- | --- |
| mandarin.lua | parse(text), duration(tokens), frames(tokens,fps,n,smooth,spans) | Reading overrides, compound vowel motion and smoothing. A token carries py or pause. One optional {first,last} span per spoken token. |
| speech.lua | factory(mandarin, mode) | auto, en, pinyin. Latin token lookup and syllable approximation are independent of panel language. |
| timing.lua | render(engine,text,fps,seconds,speed,smooth,pause,ui) | Returns rows and n, or nil and an error. |
| acoustics.lua | duration(bytes), analyze(bytes,lo,hi,fps,n,smooth), align(data,tokens) | Signal analysis returns rows and activity. Alignment estimates speech windows from relative token lengths, pauses and local energy minima. |
| profile.lua | profile(sa,ent,manual) | Returns a converter and vowel count. Missing vowels use combinations or the native mouth map. |
| layer.lua | merge(state,values,replace), lift(track,record,ids) | Merge local controllers and restore prior mouth values. Discard the working copy on conflict. |
| plan.lua | plan(parameters,fps) | Reads WAV data from the game filesystem and packs seven bytes per sample. |
| client.lua / server.lua | object menu, history and track adapters | The single-player adapter transfers the recipe and packed shapes locally for scene recovery. WAV bytes stay on disk. |
| panel.lua | open | Remembers the UTF-8 character offset on blur and restores focus after inserting ASCII timing tags. |
| scenes.lua / recipe.lua | scene callbacks and validated settings | Restore verified lip clips after scene loading. |

### Separate tracks

Each speaker gets one hidden native object for separate clips. The editor owns the object's face track, interpolation and undo. Scene data keeps the link independently of recipe recovery, so native hand edits can play even if a recipe is no longer safe to replace. The client overlays mapped mouth weights during rendering. The source actor's face keys stay independent. Separate playback depends on the addon. No editor source changes are needed.

### Speech transitions and curves

The transition filter operates in seconds and preserves silent spans and closed-lip contacts. The fitter compares four native curves after mapping to model controls. It stores a single outgoing curve per generated mouth pose. Existing shared keys keep their easing. The 7/255 tolerance measures deviation from mapped, smoothed samples before game serialization. It does not measure phonetic accuracy.

The optional steps map records retained frames and outgoing easings. Absent steps indicate dense legacy clips. Inserted mouth keys in a gap invalidate replacement. Unrelated local expression keys remain editable. Drafts are per actor and scoped to the current scene.

### Earlier dense sampling results

Some comparison counts below describe the original frame-by-frame capture. Fitted clips have a variable number of native keys.

### Display and file selection

The single-player UI filters marked control objects and delegates slider edits to native EditFlex. Ambiguous names skip tree filtering. An unfamiliar layout retains native controls. Rendering uses a client-local choice of replacement, addition relative to neutral or linear blending with a configurable lip share. Muted tracks and neutral gaps leave the face alone. The WAV picker validates files under the game data and sound roots. Only the explicit add action inserts audio. Keep the recording with the project.

Run `lua tests/audio_picker.lua`, `lua tests/proxy_ui.lua` and `lua tests/blend.lua` from the repository root for simulated UI, file and rendering checks.

A 30 FPS single-player test saved two clips with 124 keys on a single control object. A separately keyed full-face pose retained only its manual value. Scene reload assigned new object IDs and restored both clips. Native move, undo, mute, panel update, clip movement and deletion were checked. Single-frame exports used the built-in renderer. Long video export and multiplayer are unverified.

### Clip identity

Each write records prior values, written values and its operation ID. A server-side weak table associates key objects with the operation without adding fields to saved keys. Updates check the scene, entity, model, frame rate, ownership, mouth values, easing and control points. They lift the clip on a working copy before merging. Manual conflicts and overlapping owned frames stop the write. Native history handles undo and redo. Punctuation scaling leaves explicit timing tags intact.

In a two-line UI test the first clip changed from 100% to 60% strength. All 66 keys of the second line stayed identical. Retiming moved the first end from frame 71 to 84. Checks covered a simultaneous blink, removal, undo, redo and refusal to overwrite a manual mouth change.

### Scene recovery

Clip identity lives alongside the native face track. Single-player component data stores the transcript, timing, packed samples, controller names, audio references and prior mouth values. After scene objects load, the adapter validates records before linking them to native keys. A move copies existing mouth values to avoid a second quantization. Unverified records never grant replacement rights. Saving in an editor without the addon may drop this metadata.

The single-player scene round trip covered 385 native keys across mixed, English and combined Mandarin dialogue. Checks included overlap refusal, update, undo, redo, move, removal and hand-edited channels. A separate game launch restored three records. Pause insertion was exercised with Chinese and English text, repeated clicks, a custom value and an end-of-line insertion.

### Direct keys on the actor (compatibility mode)

GM:FM resolves full-face poses and individual slider curves on a single face track. A new slider edit can replace the key object at a speech frame. Removing a clip retains the initial pose when other expressions need it, so later keys do not influence the start prematurely. A separate native row would require editor support for track identity, evaluation, persistence and undo. In direct mode clip controls operate on the logical layer only.

Single-player tests applied brow, blink and smile keys after generation. A 30 FPS rig also received a full-face key. The 60 FPS rig lacked the extra brow shape. Sampling 127 frames on each rig after update, scene reload and removal showed less than 0.000001 deviation on the measured non-speech controls. This covers distinct sliders, not arbitrary shared mouth edits.

## Native comparison

In the tested GM:FM build, right-click a timeline sound clip, choose Lip sync and pick a character. Native support includes embedded Source phoneme data and an amplitude fallback. It can work with other decodable audio formats and already produces editable face keys. For annotated speech, try that path first.

The editor uses one face track per object. Local keys select individual flexes. The addon keeps per-segment metadata alongside native history and rejects stale restoration requests. The adapter depends on the tested track and undo structures. Test with a disposable scene after editor updates.

## Validation scope

- Single-player comparison with the same character and one unannotated Mandarin WAV. Text used the transcript and duration only. Native produced 56 keys at 30 FPS and 75 at 60 FPS. The three modes wrote 171 and 340 respectively. Key counts measure sampling density, not quality.
- The tested anime rig has A/I/U/O. The native unannotated WAV run activated A/I. All three addon modes used all four. Results depend on the rig and source.
- Extra combined-mode writes at 24, 25 and 50 FPS. Move, regenerate and remove restored independent brow, blink and smile values. Multiplayer, cross-version project round trips and arbitrary rigs remain unverified.
- A 30 FPS single-player scene saved and reloaded four clips across two speakers with overlapping dialogue and separate control objects. Updating the second speaker kept the clip start. Undoing the update, removing the clip and undoing removal restored the count to 60 keys. Both manual brow keys remained. The first speaker’s 85 lip keys and three clip recipes matched the original project in the saved two-speaker scene.

## Playhead, mapping and preview

Creation and explicit moves use the playhead or a manual frame. Updates keep the recorded start. Language, guide status, playhead choice and model mappings are local preferences. Each clip retains its own mapping. Vowel previews use the same mapping as generation and restore client-side render weights. Playback and rendering cancel the preview. Strength travels in tenths of a percentage point and stays in percentage units in scene data.

## Menu compatibility

The separate addon attaches its button to TopBar via SPeditor_UIBuilt in menubar.lua. The button reattaches after UI rebuilds and can collapse to its icon on narrow bars. If the menu is unavailable, try the character context menu or `gmfm_lipsync`. The addon still relies on GM:FM face tracks, undo and scene handling. Check a copy of your scene after editor changes.

In-game checks covered the Chinese and English buttons under Steam 2004 and GMod XP, selection of a character or its lip object, skipping the first-run guide and opening the panel again.
