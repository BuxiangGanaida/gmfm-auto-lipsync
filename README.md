# GM:FM Auto Lip Sync

**Beta 2** · A community addon for [GM:FM](https://steamcommunity.com/sharedfiles/filedetails/?id=3817852435) in Garry's Mod.

Turn a line of dialogue, a PCM WAV, or both into editable mouth keys. Type a line before recording, or use matching words to guide the timing of a finished take. The addon runs locally without a web service or extra runtime. The interface supports English and Simplified Chinese.

Text mode supports Mandarin, pinyin, English and mixed lines. Audio mode estimates mouth motion from the signal. It cannot transcribe words. Combined mode uses the transcript for pronunciation and estimates timing from the recording. Review timing on fast speech and check vowel mapping on unfamiliar rigs.

[Download Beta 2](https://github.com/BuxiangGanaida/gmfm-auto-lipsync/releases/tag/v0.1.0-beta.2) · [Engineering notes](docs/ENGINEERING.md)

[Subscribe on Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3857803093)

## Install and get started

Install Garry's Mod and GM:FM first. Use the attached `gmfm_auto_lipsync-beta2.zip` from the release page for manual installation. This is a separate addon. Leave the GM:FM files intact and avoid mounting both a Workshop copy and a manual copy. Close the game. Move any old installation out of the addons folder, then extract the install ZIP so that `garrysmod/addons/gmfm_auto_lipsync/` directly contains `lua` and `addon.json`. Restart the game. Use a character with mouth flexes.

1. Select a character and click **Auto Lip Sync** (the purple face next to **Help**). You can also right-click a character and choose **Auto Lip Sync**, or run `gmfm_lipsync` in the console. Start with an eight-second timeline at 30 FPS and pause at frame zero.
2. **Text** estimates timing when duration is zero. Type “Hello world!” and put the caret between the words. Click **Insert Pause** to add `{0.1s}`. Change the adjacent seconds field first for a custom pause. Focus returns to the line after the tag. See Timing tags below for manual controls. Full-width punctuation is supported. Avoid nesting. Allow at least one frame per pause. Local rate ranges from 0.5× to 2×. An explicit total duration reserves the specified holds, rests and fixed phrases first.
3. **Audio** reads an existing timeline WAV with its trim and speed. Switch back to Audio or Combined to refresh the list. Energy, frequency bands and silence guide the mouth motion. **Combined** estimates syllable timing from the waveform and matching dialogue. Omit tags and stage directions. Use clean speech. Neither mode transcribes audio.
4. Check the frame range and click **Generate new**. Select a **Lip Sync** clip to restore its settings. Edit the text or controls and click **Update Lip Sync**. The start stays fixed. Automatic timing may change the end. Use a fixed duration under **Advanced** to constrain it. Parameter changes alone write no keys.
5. **Go to clip** seeks to the start. Position the playhead, or turn off **Auto Playhead** to type a destination frame. Click **Move to start**. The audio stays put. **Remove clip** restores prior mouth values where possible. Use Ctrl+Z to undo.
6. **Advanced** exposes pronunciation, smoothing, strength and **Model flex mapping**. Override individual A/I/U/E/O shapes as needed. Unassigned shapes use automatic detection. Interface language and pronunciation are separate. Select English or pinyin when Auto misreads Latin words. English uses a small dictionary and approximate syllables. Names and acronyms may need adjustment. Preferences and model mappings are local.

### Emphasize a word

In **Text**, drag across complete words or characters and choose **Soft** or **Strong**. For example, try `Wait!{0.3s} What did you {strong:say}?`. To change a marked phrase, click inside the tag. **Normal** removes the tag around the whole phrase. Check the marked range, then click **Generate new** or **Update Lip Sync**. The recording stays unchanged.

If dragging misses the intended range, open **Advanced**. Place the caret before the first word, click **Mark start**, move the caret past the last word, then choose a strength. Keyboard selection alone may not be detected. You can also type `{soft:thank you}` or `{strong:stop}`. Keep tags separate and avoid splitting words. Remove strength tags before regenerating a line with Beta 1.

### Timing tags

In Text mode, use `{0.3s}` for a pause, `{x1.5:quick}` to change the local rate, `go{+0.3}` to hold the preceding sound or `{2s:thank you}` for a fixed duration. Do not nest tags. For Combined mode, enter the transcript without timing tags.

### Drafts and curves

Reopen the panel on the same actor to resume the last in-memory draft. Loading a scene, changing maps or exiting the game clears temporary drafts. Generate a clip and save the scene for longer-term storage. Overwrite permission is never restored from a draft.

New and updated clips retain speech landmarks and fit native sine, ease-in, ease-out or linear segments. Smoothing also affects transitions and closure. To compare an older clip, save a copy and choose **Update Lip Sync** on that clip. Existing animations stay intact until updated. Gaps between retained keys still belong to the clip. Inserting a manual mouth key there can prevent automatic replacement.

### Choosing and importing recordings

Copy a PCM WAV into `garrysmod/data/speditor/sounds/`. In Audio or Combined, click **Browse…**. Select a file or enter its filename or a relative path under `data/` or `sound/`. GMod uses virtual search paths. Absolute system paths are unavailable.

Double-click or choose **Use only** to analyze the entire file at the specified first frame without adding sound. **Add to timeline and use** adds a non-spatial sound. Generate lip keys separately. Undo each operation individually.

For native import, select the speaker, place the playhead and click the speaker with a plus sign in the timeline toolbar. Open **My files**. Optionally enable attachment to the selected object and Voice for spatial speech. Double-click the WAV. Choose that timeline clip in the addon to use its trims and speed.

### Defaults

The guide opens automatically only once. Skip it or reopen it later with **?**. The interface follows the game language initially. Chinese locales use Chinese and all others use English. The language button saves your preference.

**Auto Playhead** starts enabled. **Generate new** reads the playhead when clicked. For a timeline WAV, first position the playhead at its start. Turn off Auto Playhead to enter a frame manually. Updating a clip always keeps its existing start.

Pause with the actor in view. In **Model flex mapping**, preview A, E, I, O and U. Missing vowels may use a blend. Adjust the selectors and click **Save for this model**. Each preview lasts about 1.65 seconds and only changes the local viewport. No keys are written.

Basic is the initial layout. An unmodified preset with 85% strength and 0.32 smoothing moves to the new defaults. Old clips keep their settings. **Reset defaults** clears saved speech preferences and resets this draft to 45% mouth strength, 0.48 smoothing, 1× rate and punctuation, automatic pronunciation and length, and a 0.1 s pause button. It clears the overwrite option. The character, mode, dialogue, audio, start frame and model mapping remain selected. Existing keys stay unchanged until you apply an update.

### Editing and sharing

**Separate tracks are the default for new single-player clips.** Generate on the original actor. A hidden **Lip Sync** object stores the native keys on its own Face row. Use M on the control object to mute. Each speaker needs one extra object. Leave it hidden and keep it for reuse and undo, even when empty. Key brows, blinks and smiles on the actor. Select the speaker-icon object for its mapped mouth sliders. Under Advanced, Global blend controls shared mouth channels on all separate tracks. Replace gives speech priority by default. Add applies the difference from neutral and clamps the result. Mix blends both weights with a default 65% lip share. Changes apply immediately and stay on this computer, outside the scene. The actor's underlying keys stay intact. Use Move to start for changes you intend to regenerate. Native key edits can invalidate the corresponding clip record.

**Keep the addon installed for playback and rendering with separate tracks.** To prepare a scene that plays without the addon, disable **Use a separate track for new clips** in Advanced before generating. This writes local keys directly on the actor's Face track. Existing clips stay where they were created. Other game modes still use direct keys. Multiplayer is untested.

Existing mouth keys are protected by default. Replacing unassigned keys on creation requires an explicit opt-in. Two clips on the same lip track cannot overlap, even by one endpoint. Move the next clip or shorten the line. Conflicting hand edits block replacement.

Single-player scene files include **plain-text dialogue**, settings, mappings, recovery data and relative audio references for recoverable clips. Review before sharing. Keep the original audio for regeneration. Older or modified keys without a verified clip remain editable in GM:FM. Saving again without the addon may discard clip records. Keep a backup.

Recommended rates are 30 FPS for dialogue and 60 FPS for fast speech or close-ups. Each clip spans at most 30 seconds or 1800 frame intervals, whichever is shorter. Use mono or stereo integer PCM WAV, 8/16/24/32 bit, 8–192 kHz, up to 64 MiB.

## Credits and license

Community addon by **BiliBili:不想干挨打**. GM:FM is a separate project. This addon does not include the base editor.

Original code is under [MIT](LICENSE). Reading data carries the [Unicode notice](UNICODE-LICENSE.txt). No game, GM:FM, model, font or voice assets are bundled with the addon.
