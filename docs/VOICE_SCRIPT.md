# Voice script

Every spoken line in the game, in play order. 29 lines: 20 Rat King, 9 Scientist.
Hints are on-screen control prompts and are not spoken. File names are the suggested name for each recording. The Code column links to where the line is written (several lines can share one spot).

## Tutorial

| File name | Who | Line | Hint (not spoken) | Code |
|---|---|---|---|---|
| Tutorial_SayStart_1 | Rat King | ugh. another mornin in this dump. and i can smell it... the cheese is in here somewhere. | Esc shows the controls | [tutorial.tscn:878](../Scenes/levels/tutorial.tscn#L878) |
| Tutorial_SayStart_2 | Rat King | couple of my guys wanderin around like idiots. they're my idiots tho. | E on a glowing rat recruits it. E pulls the lever | [tutorial.tscn:878](../Scenes/levels/tutorial.tscn#L878) |
| Tutorial_SayPlate_1 | Rat King | plate don't care about me, only rats. fine. you two, go sit on it. | aim at it, hold Q, pick Go To | [tutorial.tscn:889](../Scenes/levels/tutorial.tscn#L889) |
| Tutorial_SayCage_1 | Scientist | K-1 is OUT of its cage. AGAIN. ...and it found the other cages! no, let it. this is data. | | [tutorial.tscn:901](../Scenes/levels/tutorial.tscn#L901) |
| Tutorial_SayCage2_1 | Rat King | they caged my guys?? nobody cages my guys. gotta be a key around here somewhere. | E on the cage | [tutorial.tscn:912](../Scenes/levels/tutorial.tscn#L912) |
| Tutorial_SayStack_1 | Rat King | button's way up there. ok boys, pile up, the king's goin up. | Q, Stack. it's on a timer, move it | [tutorial.tscn:923](../Scenes/levels/tutorial.tscn#L923) |
| Tutorial_SayBridge_1 | Rat King | spikes, and way too far to jump. alright, make me a bridge. nobody's gettin poked today. | face the gap, Q, Bridge. Follow calls em back | [tutorial.tscn:934](../Scenes/levels/tutorial.tscn#L934) |
| Tutorial_SayGate_1 | Rat King | two locks. three of yous on the plate, i got the lever. | | [tutorial.tscn:945](../Scenes/levels/tutorial.tscn#L945) |
| Tutorial_SayExit_1 | Scientist | run along, K-1. enjoy the sewers. the cheese stays with ME. ...good luck getting it. | | [tutorial.tscn:968](../Scenes/levels/tutorial.tscn#L968) |

## Hideout

| File name | Who | Line | Hint (not spoken) | Code |
|---|---|---|---|---|
| Hideout_SayHome_1 | Rat King | home sweet sewer. no lab coats down here. | | [hideout.tscn:663](../Scenes/levels/hideout.tscn#L663) |
| Hideout_SayHome_2 | Rat King | left wing, right wing. the cheese pipe stays shut till both are done. then... cheese. | | [hideout.tscn:663](../Scenes/levels/hideout.tscn#L663) |
| Hideout_SealedPipe | Rat King | locked up tight. gotta clear the left and right wings first. | | [pipe.gd:10](../Scripts/pipe.gd#L10) |

## Left and right wings

| File name | Who | Line | Hint (not spoken) | Code |
|---|---|---|---|---|
| LeftZone_SayArrive_1 | Scientist | K-1's in the left wing, with FRIENDS! cameras! CAMERAS! somebody write this down!! | | [left_zone.tscn:942](../Scenes/levels/left_zone.tscn#L942) |
| LeftZone_SayPlates_1 | Rat King | two plates, two rats each. gotta split the crew up. | left click rats to tag em, then command | [left_zone.tscn:953](../Scenes/levels/left_zone.tscn#L953) |
| RightZone_SayArrive_1 | Scientist | let's see how it handles my SPIKES. it's learning so fast... FASCINATING. also terrifying. mostly fascinating. | | [right_zone.tscn:713](../Scenes/levels/right_zone.tscn#L713) |
| RightZone_SaySlalom_1 | Rat King | spikes all over. relax, my guys just faint, they always find me again. tough little idiots. | | [right_zone.tscn:724](../Scenes/levels/right_zone.tscn#L724) |

## Final zone

| File name | Who | Line | Hint (not spoken) | Code |
|---|---|---|---|---|
| FinalZone_SayCrack_1 | Rat King | cracked wall. a big enough fist goes right through that. | aim at the wall, Q, Fist | [final_zone.tscn:703](../Scenes/levels/final_zone.tscn#L703) |
| FinalZone_SayHall_1 | Rat King | floor's live the whole way. too long for a bridge. boys, gimme a ride. | Q, Vehicle. Follow gets off | [final_zone.tscn:714](../Scenes/levels/final_zone.tscn#L714) |
| FinalZone_SayCrack2_1 | Rat King | another one. fist it. | | [final_zone.tscn:725](../Scenes/levels/final_zone.tscn#L725) |
| Final_Encounter_1 | Scientist | STOP, K-1! that cheese MADE you! you want MORE?! | | [final_encounter.gd:48](../Scripts/final_encounter.gd#L48) |
| Final_Encounter_2 | Rat King | huh? one of my guys was hidin back there the whole time. c'mere, kid. | E | [final_encounter.gd:65](../Scripts/final_encounter.gd#L65) |
| Final_Encounter_GiantRat | Scientist | wh-- how long has THAT been back there?! | | [final_encounter.gd:66](../Scripts/final_encounter.gd#L66) |
| Final_Encounter_3 | Rat King | that makes a hundred. ok four-eyes, time for somethin BIG. | Q, Ratazord | [final_encounter.gd:82](../Scripts/final_encounter.gd#L82) |
| Final_Encounter_Return | Scientist | where did you get ALL those?! STAY BACK, K-1! i'll call security! i'll call EVERYONE! | | [final_encounter.gd:42](../Scripts/final_encounter.gd#L42) |
| Final_Ratazord_1 | Scientist | they're all ONE rat?! that wasn't supposed to happen-- | | [rat_manager.gd:258](../Scripts/rat_manager.gd#L258) |
| Final_Ratazord_2 | Scientist | NOOOOooo... my RESEARCH... | | [rat_manager.gd:275](../Scripts/rat_manager.gd#L275) |
| Final_Ratazord_3 | Rat King | that's what ya get, four-eyes. now crack that glass. | Q, Giant Fist | [rat_manager.gd:267](../Scripts/rat_manager.gd#L267) |
| Final_Cheese | Rat King | got it. GOT IT. back to the hideout, boys. | | [cheese_pickup.gd:32](../Scripts/cheese_pickup.gd#L32) |
| Ratazord_JustForFun | Rat King | RATAZORD! ...yeah, i just like doin that. | | [rat_manager.gd:246](../Scripts/rat_manager.gd#L246) |

## Where the lines live

- Tutorial, hideout, wing and `FinalZone_Say*` lines: the dialogue triggers in `Scenes/levels/*.tscn`.
- `Final_*`, `Ratazord_JustForFun`, `Hideout_SealedPipe`: written in `Scripts/final_encounter.gd`, `Scripts/rat_manager.gd`, `Scripts/cheese_pickup.gd` and `Scripts/pipe.gd`.
- The left wing, right wing and final zone are being reworked by the team, so those lines may change. Update this file when they do.
