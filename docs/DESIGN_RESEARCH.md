# Three games hiding in the camp drawings

**Back Special Delivery for one room.** Knock a flying banana into a socket
and ride the belt through the shutter. One shot changes the route for both
players. That's the strongest reason to put two people on this couch.

These are proposals for the modern game. The July 2000 Museum stays separate.

## What the current game rewards

The first [five stages][data] require [kill quotas][campaign] before their
mid-bosses. The [factory][screenshot] asks for 26 kills and three cores.
The [chair][player] can dash at 740 pixels per second, yet parking in one
good spot could be a sensible strategy. Give that speed a job.

A [pickup][pickup] pulls toward you. A [thrown banana][banana] hurts you.
Both are tiny yellow crescents edged in black. Giving fruit a third job
could confuse anyone coming from the campaign.

## A. Special Delivery

**A courier heist for one or two.** The King taxes every parcel that goes
through the [factory's BOSS door][factory]. Frodo has already paid postage.
An ape on the night shift throws him a live battery while the foreman is
looking away. Steal back the mail. The last box contains the King's stamp.

The [prototype][relay] has three parcel crossings. Take the lower route
past a spill or [return a harmless toss][battery] to open the express belt.
The destination changes sides after each delivery. The risk is solving
every crossing by holding fire and rolling forward.

**In a second room, steal power.** Send one charge to the lift and the
return belt stops. Can you launch off it just before it dies? A sleepy ape
on a stool raises both feet as you shoot past. The smiling banana on the
sack winces. Save the [crooked title letters][title] for the escape, when
the King hoists ATTACK and you ride up the A to your ship.

## B. The Last Tree Cup

**A one-screen sport.** The [orbital arena][orbit] already has a striped
court, a pyramid and one ridiculous tree. Two rival gardeners need to
replant the moon. Its last seed drops between them.

Roll under the seed to lob it, wheelie through it to drive it, or hover to
meet it early. Land it on the other half to score. A sapling sprouts there
and springs the next low shot back, giving the losing player a new angle.
Play to three on the couch. Alone, return serves from the pyramid and hit
marked stripes in sequence. Rematches grow different gardens.

This is the strongest bet for a noisy room. [Maddy Thorson's TowerFall
interview][tower] describes how versus play revealed what worked after
early solo experiments. Test one seed and two chairs first. If players
camp beneath the same branch, make each sapling good for one bounce.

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
  retries. Compare personal times separately for solo and pairs. Defer
  online matchmaking until two local players want a fourth delivery.

## The decision after one playtest

Recruit six new solo players and four mixed-skill pairs. Compare the usual
room against the same room with the express belt always open. Half the solos
and half the pairs play each version first. Hide points in both versions.
The [prototype score][relay] rewards a charge as much as saving 2.5 seconds
while the time bonus lasts, which could bias the choice.

Use real pads and a shared keyboard. Give the goal once. Leave time for a
free choice between replaying either version and stopping.

1. Can five of six solo players explain what opened the shutter and trigger
   it again deliberately? If they mistake fruit for cash, fix the silhouette
   before adjusting the timing.
2. Do both partners in at least three pairs make a delivery or power the
   route? If one watches, move the throw across the carrier's route so a
   partner can intercept it from the far side.
3. Do at least six of the ten groups voluntarily replay the switch version?
   Ask what they want to do differently. If the always-open belt wins even
   after players understand the shot, keep the ride and cut the switch.

Log misses, route, who powered the belt and who delivered. Use these small
samples to choose the next prototype. If all three tests pass, try stealing
power. If most groups quit after both versions, hand them The Last Tree Cup.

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
[tower]: https://blog.playstation.com/2014/03/14/towerfall-ascension-on-ps4-behind-the-arena/
[celeste]: https://www.mattmakesgames.com/articles/celeste_and_forgiveness/index.html
[kitchen]: https://blog.playstation.com/archive/2016/02/29/chaotic-co-op-cooking-game-overcooked-announced-for-ps4/
[wonder]: https://www.nintendo.com/us/whatsnew/ask-the-developer-vol-11-super-mario-bros-wonder-part-4/
[animation]: https://www.nintendo.com/en-gb/News/2023/October/Ask-the-Developer-Vol-11-Super-Mario-Bros-Wonder-Chapter-2-2460633.html
[panels]: https://ablegamers.org/our-programs/accessibility-unlocked/player-panels/
[daily]: https://blog.playstation.com/2013/11/20/daily-challenges-now-available-in-spelunky-on-ps3-and-ps-vita/
