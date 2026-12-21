# GarminWidget

Connect IQ apps for Garmin watches. Each app lives in its own folder.

| App | What it does |
|---|---|
| [basketball-stats](basketball-stats/) | Personal box score during a game: points (FT / 2 / 3), rebounds, assists, with undo |

## One-time setup

1. Install the **Connect IQ SDK Manager** from developer.garmin.com/connect-iq/sdk, download the latest SDK and the devices you want to test on.
2. Install **Java** (the compiler needs a JDK, 17+ is fine).
3. In VS Code, install the **Monkey C** extension (by Garmin), then run `Monkey C: Verify Installation`.
4. Run `Monkey C: Generate a Developer Key` once. Keep the key outside this folder, it's what signs your builds.

## Check what's installed

```
powershell -ExecutionPolicy Bypass -File tools\check-sdk.ps1
```

Reports Java, the active SDK, whether the simulator exists, which devices are downloaded (and whether `fenix6pro` is one of them), and your developer key. Pass another product id to check a different watch: `tools\check-sdk.ps1 fr965`.

## Run in the simulator

Open `basketball-stats/` in VS Code, press F5, pick **fenix6pro**. Only devices you downloaded in the SDK Manager show up in that list.

To test recording in the simulator, turn on fake sensor data (Simulation > FIT Data > Simulate Data) so heart rate and timer values flow while the activity runs.

## Put it on your watch

`Monkey C: Build for Device`, pick your watch, then copy the `.prg` onto the watch's `GARMIN/APPS` folder over USB.

## basketball-stats controls

Two screens: your stats, and the scoreboard (US : THEM). Hold DOWN to switch.

| Input | Stats screen | Scoreboard |
|---|---|---|
| UP | Previous action | Switch team: US / THEM |
| DOWN | Next action: +2, +3, +1 FT, REB, AST | Basket value: 1 / 2 / 3 |
| Hold DOWN | Go to scoreboard | Go to stats |
| START | Log the action, with a short vibration | Log the basket |
| BACK | Undo the last entry (from either screen). Never exits the app | same |
| Hold UP | Menu: start / save / discard recording, switch screen, shots made, new game, exit | same |

Your own points count toward US automatically, so on the scoreboard you only log teammates' and opponents' baskets. On touch watches, tapping logs the selected action and tapping the REB or AST number logs that stat.

Stats are saved after every entry, so closing the app mid-game loses nothing. Only "New game" clears them.

### Recording

Hold UP > **Start recording** starts a Basketball activity. A red dot and the game timer replace the clock at the top. Heart rate and calories are recorded by the watch as usual. Points, rebounds, assists and the final score go into the FIT file as session fields (`points`, `rebounds`, `assists`, `team_score`, `opp_score`, developer field ids 0 to 4).

End it with **Save activity**. If the app closes some other way while recording, the activity is saved, not lost.

Garmin Connect only shows custom fields for apps installed from the Connect IQ Store, so with a sideloaded build the activity shows up as Basketball with HR and time, but not the box score. The fields are still in the FIT file (export original from Connect), and the `garmin` project's `@garmin/fitsdk` parser can read them.
