/*************************************************************

  Project Frodo
  File init.cpp
  
  Date Created 7-21-00
  Date Modified 7-21-00
  
  Programmer Andrew Piper

***************************************************************/
#include "main.h"

//Externs
extern Boolean Done;
extern image Title, Menu, BG, GameOver;
extern short CurrentBG;
extern short counter, MaxEnemies;
extern short GameMode, BulletCount;
extern Sprite Monkey[MAXMONKEYS], Frodo_SP, Bullets[MAXBULLETS], DeadMonkey[MAXMONKEYS];
extern enemy Monkey_Stats[MAXMONKEYS];
extern hero frodo_move;
extern short soundID[4];
short kills_rem = 10, level = 1;
image Credits, Controls, Pause_Image;

//Functions

void Initilize(void)
{
	//Declarations
	String BGfile = "data/imageres.txt";
	String SPRITEfile = "data/spriteres.txt";

	//Make Drawing Offscreen
	dpSetWindow(OFFSCREEN);

	//Enemey Sprite Loads
	for(counter = 0; counter < MAXMONKEYS; counter++)
	{
		Monkey[counter].box = dpMakeRect(0, 0, MONKEY_W, MONKEY_H);
		Monkey[counter].width = 81;
		Monkey[counter].height = 91;
		Monkey[counter].curFrame = 0;
		Monkey[counter].initSpriteID = dpLoadSprite(10, SPRITEfile);
		Monkey[counter].location = dpMakePoint(MONKEY_W, 400);
		Monkey[counter].count = 0;
		Monkey_Stats[counter].speed = 10;
		Monkey_Stats[counter].NewMove = TRUE;
		Monkey_Stats[counter].hp = 25;
		Monkey_Stats[counter].attack = 10;
		Monkey_Stats[counter].Active = FALSE;
		DeadMonkey[counter].box = dpMakeRect(0,0,55,90);
		DeadMonkey[counter].curFrame = 0;
		DeadMonkey[counter].initSpriteID = dpLoadSprite(60, SPRITEfile);
		DeadMonkey[counter].NumFrame = 12;
		DeadMonkey[counter].count = 0;
		DeadMonkey[counter].width = 0; //Width determines if it draws or not
	}

	//Hero Int
	Frodo_SP.location = dpMakePoint(72,71);
	Frodo_SP.width = 72;
	Frodo_SP.height = 71;
	Frodo_SP.initSpriteID = dpLoadSprite(20, SPRITEfile);
	Frodo_SP.curFrame = 0;
	Frodo_SP.NumFrame = 3;
	Frodo_SP.box = dpMakeRect(0,0,71,70);
	Frodo_SP.box.top += 300;
	Frodo_SP.box.bottom += 300;
	Frodo_SP.box.left += 320;
	Frodo_SP.box.right += 320;
	frodo_move.speed = 10;
	frodo_move.health = 100;
	frodo_move.lives = 3;
	frodo_move.hit_delay = 0;
	frodo_move.kills = 0;

	//Bullet Load
	for(counter = 0; counter < MAXBULLETS; counter++)
	{
		Bullets[counter].box = dpMakeRect(0,0,8,8);
		Bullets[counter].initSpriteID = dpLoadSprite(50, SPRITEfile);
		Bullets[counter].width = 8;
		Bullets[counter].height = 8;
		Bullets[counter].NumFrame = 0;//NumFrame in the bullet's case will be used to determine if it is active or not 0 = inactive 1 up 2 down 3 left 4 right
	}


	//Sound Loads
	String soundRes = "data/Soundres.txt";
	soundID[0] = dpLoadSound(1000, soundRes);//Monkeydie
	soundID[1] = dpLoadSound(1500, soundRes);//PistolShot
	soundID[2] = dpLoadSound(2000, soundRes);//HeroHit
	soundID[3] = dpLoadSound(2500, soundRes);//HealthUp


	//Title/Menu Image Loads
	Title.box = dpMakeRect(0, 0, 640, 480);
	Title.id = dpLoadImage(100, BGfile);
	Menu.box = dpMakeRect(0, 0, 640, 480);
	Menu.id = dpLoadImage(200, BGfile);
	Credits.id = dpLoadImage(400, BGfile);
	Credits.box = dpMakeRect(0, 0, 640, 480);
	Controls.id = dpLoadImage(500, BGfile);
	Controls.box = dpMakeRect(0, 0, 640, 480);
	Pause_Image.id = dpLoadImage(600, BGfile);
	Pause_Image.box = dpMakeRect(0, 0, 640, 480);
	GameOver.id = dpLoadImage(700, BGfile);
	GameOver.box = dpMakeRect(0, 0, 640, 480);

	//BKGround Loads

	BG.box = dpMakeRect(0, 0, 640, 480);
	BG.id = dpLoadImage(300, BGfile);


}

void DrawTitle(void)
{
	dpDrawImage(Title.id, Title.box);
	dpBitBlit();
	Wait(1000);
	GameMode++;
}

void DrawMenu(void)
{
	Point Mouse;
	dpDrawImage(Menu.id, Menu.box);
	dpGetUserInput();
	if(dpMouseLButtonIsDown())
	{
		Mouse = dpGetMouseLocation();
		if(Mouse.v > 397 && Mouse.v < 476 && Mouse.h > 172 && Mouse.h < 379)//Start
			GameMode = 2;
		if(Mouse.v > 397 && Mouse.v < 476 && Mouse.h > 389 && Mouse.h < 506)//Exit
			Done = TRUE;
		if(Mouse.v > 437 && Mouse.v < 474 && Mouse.h > 15 && Mouse.h < 156)//Controls
			GameMode = 4;
		if(Mouse.v > 397 && Mouse.v < 476 && Mouse.h > 516 && Mouse.h < 633)//Credits
			GameMode = 3;

	}
}

void DrawCredits(void)
{
	dpDrawImage(Credits.id, Credits.box);
	dpBitBlit();
	Wait(5000);
	GameMode = 1;
}

void DrawControls(void)
{
	dpDrawImage(Controls.id, Controls.box);
	dpBitBlit();
	Wait(5000);
	GameMode = 1;
}

void DrawBG()
{
	dpClearWindow(WHITE);
	dpDrawImage(BG.id, BG.box);
}

void Game(void)
{
	DrawBG();
	DrawHero();
	DrawEnemies();
	DrawBullets();
	BulletCollideWithMonkey();
	MonkeyHitFrodo();
	DrawDeadMonkeys();
	DrawStats();
	Level();
}

void Pause(void)
{
	Boolean Paused = TRUE;
	dpDrawImage(Pause_Image.id, Pause_Image.box);
	dpBitBlit();
	while(Paused)
	{
		dpGetUserInput();
		if(dpKeyIsPressed(KEYCODE_P))
		{
			Paused = FALSE;
		}
		Wait(80);
	}
}

void Wait(int time)
{
	/* DECLARATION(S) */
	long delay, delay2;
	
	delay = delay2 = GetTickCount();

	while(delay2 - delay < time)
		delay2 = GetTickCount();
}

void DrawStats(void)
{
	dpDrawRectangle(dpMakeRect(0,400,640, 480), BLACK, TRUE);
	dpDrawNumber(frodo_move.health, dpMakePoint(30, 420), RED);
	dpDrawNumber(frodo_move.lives, dpMakePoint(90, 420), BLUE);
	dpDrawNumber(frodo_move.kills, dpMakePoint(490, 420), YELLOW);
	dpDrawNumber(kills_rem - frodo_move.kills, dpMakePoint(530, 420), GREEN);
	dpDrawNumber(level, dpMakePoint(320, 420), CYAN);
	dpDrawText("Health", dpMakePoint(30, 400), RED);
	dpDrawText("Lives", dpMakePoint(90, 400), BLUE);
	dpDrawText("Kills", dpMakePoint(490, 400), YELLOW);
	dpDrawText("Kills Remaining", dpMakePoint(530, 400), GREEN);
	dpDrawText("LEVEL", dpMakePoint(304, 400), CYAN);
}

void Level(void)
{
	if(frodo_move.kills == kills_rem)
	{
		level++;
		for(counter = 0; counter < MAXMONKEYS; counter++)
		{
			Monkey_Stats[counter].speed += 10;
		}
		kills_rem += (30 + (short)dpRandomNumber(0, 20));
	}
}