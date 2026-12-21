# What would make you play again?

**Back Special Delivery for one room.** Knock a flying banana into a socket
and ride the belt through the shutter. One shot changes the route for both
players. That's the strongest reason to put two people on this couch.

**Then give the same wheelie a different job.** In the factory it beats a
spill. On an orbital court it sends a seed past your friend. On a lift it
catches the last ledge. Try changing the decision before changing the view.

These are hypotheses for the modern game. The July 2000 Museum stays
separate. The [field notes](#playtest-field-notes) are a plan for human
tests. We have no player results to report here.

## What changed after the first prototypes

The [route study](ROUTE_STUDY.md) works through two timing failures using the actual integrators, documents the globe projection and depth buffer, and connects environmental storytelling with a playtest that allows comic skip. See the [current controls and rewards](MODES_AND_CONTROLS.md#lookout-3d-and-field-trials). Freight Watch, the planetary viewer and the collection share one offline page. Keep camera comfort separate from the test of whether someone wants to inspect a second souvenir.

## What the current game rewards

The first [five stages][data] require [kill quotas][campaign] before their
mid-bosses. The [factory][screenshot] asks for 26 kills and three cores.
The [chair][player] can dash at 740 pixels per second, yet parking in one
good spot could be a sensible strategy. Give that speed a job.

A [pickup][pickup] pulls toward you. A [thrown banana][banana] hurts you.
Both are tiny yellow crescents edged in black. The relay's harmless
[crowned battery][mascot] has plug prongs. Watch a returning player on
the first toss. Do they reach for it, duck or send it back?

## What studies suggest testing

**Feeling capable and wanting another turn.** In a [platformer study,
experiment 1][motivation], students who felt capable and free to choose
reported more enjoyment. Only perceived competence predicted choosing
the same game over an alternative in that analysis. One assigned game
and a brief lab session limit the inference. After an accidental return,
watch for a deliberate repeat. Ask separately whether it felt good.

**Room to learn.** A [study of level ratings and voluntary play][learning]
found strong ratings for intermediate challenges, with some easy platform
levels also doing well. Ratings were better when advertised difficulty
matched observed difficulty. Level votes aggregate different players.
The controlled tasks involved guessing and exploration. Neither tells us
the ideal aiming window. Keep the forgiving lower route, then see if a
player who can already finish tries the belt to improve their line.

**How much variety?** An [analysis of multiplayer action rounds][variety]
found that time played rose then fell with the number of roles used.
Vehicle variety showed a different pattern. Longer rounds also give
players more time to switch, and duration is a weak substitute for fun.
Try a voluntary swap between carrier and opener. Forcing a swap on every
parcel could punish a pair that just found a rhythm.

**Try changing the pace.** [Valve's co-op
design talk][pacing] describes letting an intense encounter wind down
before a lull. Try a short, quiet ride in the freight car after the stamp
press. Leave steering live. Watch for players lining up a stunt together,
or trying every button to get the lift moving. Cut the wait in the latter
case. This is a production idea, with no proven ideal duration.

## A. Special Delivery

**A courier heist for one or two.** In the [proposed story][story], the
King has already signed for the three parcels that make up Fig's bench.
They're still in his [factory][factory]. Dot throws Frodo a battery while
the foreman is looking away. Steal back the mail.

The [prototype][relay] has three parcel crossings. Take the lower route
past a spill or [return a harmless toss][battery] to open the express belt.
The destination changes sides after each delivery. The risk is solving
every crossing by holding fire and rolling forward.

**In a second room, steal power.** Send one charge to the lift and the
return belt stops. Can you launch off it just before it dies? A sleepy ape
on a stool raises both feet as you shoot past. The smiling banana on the
sack winces. Save the [crooked title letters][title] for the escape, when
the King hoists ATTACK and you ride up the A to your ship.

**Try next: the Loading Bay and Handoff line (`0.9.0`).** Before tightening switches or timing gates, verify whether carrying, Brake-tossing (`S` / `K` / `B`), catching a partner's pass (`NICE PASS!`) and banking a box across the central pass shelf onto the lit dock (`LANDED!`) feels rewarding with zero clock or spill penalty. **Arcade / Field trials / Loading bay** pairs that open toy test with **Handoff line**, a point-free three-parcel run whose overhead belt cycles on a 2.6 s rhythm (1.8 s running with a 0.45 s warning flash before an 0.8 s gap). Compare both solo and in pairs to see when players choose the upper belt versus tossing below.

## B. The Last Tree Cup

**A one-screen sport.** The [orbital arena][orbit] already has a striped
court, a pyramid and one ridiculous tree. Fig plants in rows. Pip plants
wherever the seed lands. Every point plants a tree there. The next low
shot that reaches it springs back, then that tree is spent.

[The court][cup] uses the [chair's familiar moves][rider]. Contact sends
the seed back. Roll underneath to lob to the middle, wheelie for a long
drive or meet it in the air to drop it short. First to three wins.
[The TowerFall design interview][tower] describes how competition revealed
possibilities for solo play. Here each format asks a different question.

- **Solo. Can I choose my shot?** Aim for the middle stripe, then the far
  one, then the short one. The first serve lines up with the chair. Staying
  still can score. Watch the second and third attempts for an intentional
  drive or short return. Can the player explain why the wrong stripe earns
  another serve while a miss on their own side gives the pyramid a point?
  If they keep lobbing, preview the landing stripe during the windup.
- **Versus. Can I outthink my friend?** Record the first time a player
  changes their target to avoid a tree or lets a tree defend their half.
  Did the opponent anticipate the rebound? Ask each player separately
  what won the point. Record who initiates a rematch and whether the other
  player wants it too. A long rally can include automatic rebounds.
- **Test the tree.** In a separate comparison, alternate the order of the
  normal court and one with decorative trees. Keep serves, speed and
  scoring identical. Watch for changed shot choices after a point. If
  people see the rebound as a scoring error, show the branches bend before
  contact. If they still prefer the plain court, keep that version.

Run the Cup separately from the relay comparison. After both activities
are familiar, offer another delivery, another match or stopping. Record
the choice and why. If the players return on another day, note what they
pick first before showing them anything new. Keep the relay thresholds
specific to the relay.

**Implemented comparisons (`0.10.0`–`0.11.0`).** **Arcade / Field trials / Tree Cup** (`Spring saplings` vs `Decorative trees`, with visible pre-contact bending on rebounding saplings), **Handoff line**'s 120 ms belt-carry launch grace + tire streak, and **Power steal**'s belt-or-lift power toggle are now playable from Field trials with game rules isolated from campaign saves.

## C. The Pause Union

**A turn-based backstage comedy.** [Three apes have been holding up
PAUSE][pause] since July 2000. Their shift is over. As the stage manager,
get all three to the break room without dropping the sign on the cast.

Pick a letter, rotate it onto a pair of pegs, then advance the scene one
beat. Wedge the A under the sign to free an ape. Turn the U into a cradle
to catch another. Undo freely. Keep the actual pause button available.
Play solo or pass the pad after each move. Replay each set for a shorter
solution or a secret curtain call with all five letters still readable.

This preserves the camp's oddest joke and sacrifices the thrill of driving.
Try paper cutouts first. If every group finds the same placement sequence,
use the idea for a single intermission.

## When a new viewpoint earns its place

[Nintendo and Grezzo's designers][perspective] describe using the same
object in two views. Height is clearer from the side and footprint from
above. A [camera study in a 3D maze][camera] found that camera settings
changed which objects were visible, with no simple linear relationship
between those measures and perceived challenge. The study compared views
in one maze game. It did not test mid-jump cuts or two riders on a couch.

1. **Try height first.** Run the elevator vertically in side view. Keep
   left and right, wheelie timing and the service platform familiar. Have
   one rider miss a landing while the other climbs. Both chairs, the next
   landing and the recovery route must stay readable.
2. **Try overhead only for a decision it reveals.** In Future City, show
   the tram junction from above at a stopped depot. Can players now see
   which switch sends the tram under them? Compare the same junction
   with a side-view sign. Keep timing, track layout and inputs fixed.
3. **Check the return to play.** Keep the lit destination on the same
   side of the screen. Avoid cuts in the air. Watch each rider's first
   input, any wrong turn, lost partner, discomfort or missed landing.
   Ask where they expected to go. If the overhead view adds confusion
   without a better route choice, keep the sign. Offer a fixed view.

## What to try in the factory

- **Let players commit early.** [Celeste's movement notes][celeste] describe
  forgiving early jumps and briefly preserving lift speed. Our chair already
  buffers jumps for 120 ms. Try keeping belt speed for the same interval
  after power cuts. Draw a tire streak so the player sees the launch.
- **Make room for two decisions.** [Ghost Town's prototype][kitchen] got
  teams dividing work under pressure. [Nintendo's designers][wonder] gave
  local partners ways to rescue each other. Let either rider carry or
  deflect. Give the rider ahead a clear shot back toward the incoming fruit.
  Keep both riders and the shutter in frame. Test one stick plus jump/hover,
  wheelie and deflect, with remapping, toggle hover and optional auto-aim
  for either seat. Keep pause and controller reassignment.
- **Show the circuit.** [Nintendo's animation team][animation] used poses
  to communicate state. Give the ape a full windup. Match the [mascot's
  lightning bolt][mascot] on the socket and the flying fruit. A pulse runs
  down a crooked wire. The teeth move and the motor catches. Check the
  sequence muted and in grayscale from the far end of a sofa.
- **Give Frodo a life off the clock.** He collects stamps and lies about
  taking shortcuts. Pay wheelchair users to review the poses, chair setup
  and script while changes are cheap. Test input fatigue separately.
  [AbleGamers Player Panels][panels] offers a model for paid participation.
- **Make a rematch easy.** [Derek Yu's account of Spelunky][daily] explains
  how a shared seed lets players compare runs. Offer a short route code
  for a fixed sequence of throws and belt directions, with unlimited
  retries. Compare personal times separately for solo and pairs.

## Playtest field notes

Follow the [roadmap's first playtest][playtest]. Recruit **five first-time
solo players and three pairs** with varied controller experience. Let
people stop at any point. Take local notes with permission and ask
separately before recording clips. Keep background telemetry off.

1. Start at Title. Say only “Deliver three packages.” Let the player
   choose a route. Record where they look, the first miss, the first
   deliberate return and the moment they can explain the shutter.
2. Compare the relay against an always-on belt prototype. Alternate
   which version comes first within solos and pairs. Keep the device,
   toss timing and room layout fixed. Hide points and best scores in
   both. A [charge][relay] pays as much as saving 2.5 seconds while
   the time bonus lasts.
3. On the third crossing, record the player's plan if they voice one,
   their route and launch timing. Watch who carries, who opens, who
   waits and whether the jobs change. Mark an accidental pickup separately.
4. Give Retry and Menu equal prominence. The [current result screen][relay]
   preselects Retry. Check for a stray confirm before counting another run.
   Count a voluntary replay only after a finish, with no prompt. Keep
   forced restarts, the assigned comparison run and stopping separate.
5. After the choice ask “What were you trying to do when you missed?”
   “Which bit, if any, did you enjoy?” and “What would you try on one
   more run?” Get each partner's account before discussing it together.
   [Valve's playtesting notes][method] flag group pressure and the limits
   of inferring emotion from observation. Keep disagreements in the notes.

Copy this card per run. A laugh, a clear and a rematch can tell different
stories. Record what happened before interpreting why.

| Field | Note |
| --- | --- |
| Setup | Anonymous ID, build, mode, variant order, device and seats |
| First obstacle | Intended action, actual outcome and recovery |
| Relay | Route per parcel, first return, explanation, swap and waits |
| Cup | Shot chosen, first tree rebound, change of target, final score |
| View change | First input, next landing and partner visible, discomfort |
| Free choice | Retry, Menu, stop or unclear. Who initiated? |
| Enjoyment | Exact words from each player, including anything they disliked |
| Interpretation | One possible explanation, one change to test |

**Make the next build decision.** Aim for four of five solo players to
finish uncoached and explain the shortcut, three of five to choose another
run, and two of three pairs to divide jobs deliberately and switch once.
Any unrecoverable state blocks expansion. These are local design decisions,
with too few observations to estimate audience preferences.

- If both versions are equally appealing, keep the ride and change the
  switch. If aiming interrupts steering, widen the return window, then
  test a wheelie deflection separately.
- If a partner watches, test a parcel pass. If both players chose fixed
  roles and liked them, record that even though the swap target failed.
- If players enjoy the room and want another route, test stealing power.
  Change one variable per round. Keep an enjoyable one-off as a campaign
  beat if nobody wants it on repeat.

[campaign]: ../game/scripts/modes/deluxe_game.gd
[data]: ../game/scripts/autoload/game_data.gd
[screenshot]: screenshots/03-act4-banana-plant.png
[player]: ../game/scripts/entities/player.gd
[pickup]: ../game/scripts/entities/pickup.gd
[banana]: ../game/scripts/entities/banana_projectile.gd
[relay]: ../game/scripts/modes/special_delivery.gd
[battery]: ../game/scripts/modes/delivery_banana.gd
[mascot]: ../game/assets/arcade/crown_banana.png
[factory]: ../game/assets/bg/inside_bp.png
[title]: ../game/assets/bg/title.png
[orbit]: ../game/assets/bg/boss_arena.png
[pause]: ../game/assets/bg/pause.png
[cup]: ../game/scripts/modes/tree_cup.gd
[rider]: ../game/scripts/modes/tree_cup_rider.gd
[story]: LORE_AND_WORLD.md
[playtest]: ROADMAP.md#the-first-playtest
[motivation]: https://selfdeterminationtheory.org/wp-content/uploads/2020/10/2006_RyanRigbyPrzybylski_MandE.pdf
[learning]: https://pmc.ncbi.nlm.nih.gov/articles/PMC12488971/
[variety]: https://pure.port.ac.uk/ws/files/8060373/COXj_2017_cright_MDE_Variety_in_the_video_game_industry.pdf
[pacing]: https://cdn.fastly.steamstatic.com/apps/valve/2009/GDC2009_ReplayableCooperativeGameDesign_Left4Dead.pdf
[method]: https://cdn.fastly.steamstatic.com/apps/valve/2009/GDC2009_ValvesApproachToPlaytesting.pdf
[perspective]: https://www.nintendo.com/en-gb/News/2024/September/Ask-the-Developer-Vol-13-The-Legend-of-Zelda-Echoes-of-Wisdom-Chapter-1-2659909.html
[camera]: https://cdn.aaai.org/ojs/12359/12359-52-15887-1-2-20201228.pdf
[tower]: https://blog.playstation.com/2014/03/14/towerfall-ascension-on-ps4-behind-the-arena/
[celeste]: https://www.mattmakesgames.com/articles/celeste_and_forgiveness/index.html
[kitchen]: https://blog.playstation.com/archive/2016/02/29/chaotic-co-op-cooking-game-overcooked-announced-for-ps4/
[wonder]: https://www.nintendo.com/us/whatsnew/ask-the-developer-vol-11-super-mario-bros-wonder-part-4/
[animation]: https://www.nintendo.com/en-gb/News/2023/October/Ask-the-Developer-Vol-11-Super-Mario-Bros-Wonder-Chapter-2-2460633.html
[panels]: https://ablegamers.org/our-programs/accessibility-unlocked/player-panels/
[daily]: https://blog.playstation.com/2013/11/20/daily-challenges-now-available-in-spelunky-on-ps3-and-ps-vita/
