/*************************************************************

  Project Frodo
  File Main.cpp
  
  Date Created 7-21-00
  Date Modified 7-21-00
  
  Programmer Andrew Piper

***************************************************************/

#include"main.h"

//Globals
Boolean Done = FALSE;
image Title, Menu, BG, GameOver;
short GameMode = 0;
short counter, MaxEnemies = 1;
short CurrentBG = 0, BulletCount = 0;
Sprite Monkey[MAXMONKEYS], Frodo_SP, Bullets[MAXBULLETS], DeadMonkey[MAXMONKEYS];
enemy Monkey_Stats[MAXMONKEYS];
hero frodo_move;
short soundID[4];
short monkeyskilled = 0;
short newmonkeytotal = 0;

dpMain(void)
{

	// WINDOW CREATION
	if(!dpCreateWindow())
	{
		Done = TRUE;
	}
	else
	{
		Initilize();
	while(!Done)
	{
		dpGetUserInput();

		if(dpKeyIsPressed(KEYCODE_ESC))
			Done = TRUE;
		else
		switch(GameMode)
		{
			case 0:
			{
				DrawTitle();
				break;
			}
			case 1:
			{
				DrawMenu();
				break;
			}
			case 2:
			{
				Game();
				break;
			}
			case 3:
			{
				DrawCredits();
				break;
			}
			case 4:
			{
				DrawControls();
				break;
			}
		}
		dpBitBlit();
		Wait(50);
	}

	}
	dpDestroyWindow();
	return 0;
}