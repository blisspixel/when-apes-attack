/* ***************************************
Project:	Hero
File:		hero.ccp

Date Created: July 21th, 2000
Last Modified: July 24th, 2000

Programmer: Brennen Jones
			Andrew Piper

Copyright DigiPen (USA) Corporation, 2000
****************************************** */

//Includes
#include "main.h"

//Externs


//Globals
extern Sprite Frodo_SP, Bullets[MAXBULLETS];
extern hero	frodo_move;
extern short BulletCount;
extern short soundID[4];

//Defines
#define FRODO_SPEED		10
#define	FRODO_FRAMES	15

#define RIGHT			0
#define LEFT			4
	
//Functions

void DrawHero(void)
{	
	HeroMovement();
	HeroCollideWithBarriers();

	dpDrawSprite(Frodo_SP.initSpriteID + Frodo_SP.curFrame, Frodo_SP.box);
	Frodo_SP.curFrame ++;
		if(Frodo_SP.curFrame == 3)
			Frodo_SP.curFrame = 0;
		if(Frodo_SP.curFrame == 6)
			Frodo_SP.curFrame = 0;
}


void HeroMovement(void) //Movement
{
	static short Jump = 0, FireRate = 0;//FireRate is TEMP;
	static Boolean InAir = FALSE, Fired = FALSE;
	dpGetUserInput();

	if(dpKeyIsPressed(KEYCODE_P))
	{
		Wait(100);
		Pause();
	}

	if(dpKeyIsPressed(KEYCODE_D) )
	{
		Frodo_SP.box.left	+= frodo_move.speed;
		Frodo_SP.box.right	+= frodo_move.speed;
		Frodo_SP.curFrame = 0;
	}


	if(dpKeyIsPressed(KEYCODE_A) )
	{
		Frodo_SP.box.left	-= frodo_move.speed;
		Frodo_SP.box.right	-= frodo_move.speed;
		Frodo_SP.curFrame = 3;
	} 
	if(BulletCount > MAXBULLETS - 1)
		BulletCount = 0;

	if(FireRate == 10)
	{
		FireRate = 0;
		Fired = FALSE;
	}

	if(dpKeyIsPressed(KEYCODE_UP) && FireRate == 0)
	{
		Bullets[BulletCount].NumFrame = 1;
		Bullets[BulletCount].box.left = Frodo_SP.box.right;
		Bullets[BulletCount].box.right = Frodo_SP.box.right + 8;
		Bullets[BulletCount].box.top = Frodo_SP.box.top + 20;
		Bullets[BulletCount].box.bottom = Frodo_SP.box.top + 28;
		BulletCount++;
		Fired = TRUE;
		dpPlaySound(soundID[1]);
	}

	if(dpKeyIsPressed(KEYCODE_DOWN) && FireRate == 0)
	{
		Bullets[BulletCount].NumFrame = 2;
		Bullets[BulletCount].box.left = Frodo_SP.box.right;
		Bullets[BulletCount].box.right = Frodo_SP.box.right + 8;
		Bullets[BulletCount].box.top = Frodo_SP.box.top + 20;
		Bullets[BulletCount].box.bottom = Frodo_SP.box.top + 28;
		BulletCount++;
		Fired = TRUE;
		dpPlaySound(soundID[1]);
	}

	if(dpKeyIsPressed(KEYCODE_LEFT) && FireRate == 0)
	{
		Bullets[BulletCount].NumFrame = 3;
		Bullets[BulletCount].box.left = Frodo_SP.box.left;
		Bullets[BulletCount].box.right = Frodo_SP.box.left + 8;
		Bullets[BulletCount].box.top = Frodo_SP.box.top + 20;
		Bullets[BulletCount].box.bottom = Frodo_SP.box.top + 28;
		BulletCount++;
		Fired = TRUE;
		Frodo_SP.curFrame = 3;
		dpPlaySound(soundID[1]);
	}

	if(dpKeyIsPressed(KEYCODE_RIGHT) && FireRate == 0)
	{
		Bullets[BulletCount].NumFrame = 4;
		Bullets[BulletCount].box.left = Frodo_SP.box.right;
		Bullets[BulletCount].box.right = Frodo_SP.box.right + 8;
		Bullets[BulletCount].box.top = Frodo_SP.box.top + 20;
		Bullets[BulletCount].box.bottom = Frodo_SP.box.top + 28;
		BulletCount++;
		Fired = TRUE;
		Frodo_SP.curFrame = 0;
		dpPlaySound(soundID[1]);
	}

	if(Fired)
		FireRate++;

	if(dpKeyIsPressed(KEYCODE_SPACEBAR) && !InAir)
	{
		InAir = TRUE;
	}
	Frodo_SP.box.bottom += 20;
	Frodo_SP.box.top += 20;
	if(InAir)
	{
		if(Jump <= 5)
		{
			Frodo_SP.box.top -= 40;
			Frodo_SP.box.bottom -= 40;
		}
		if(Jump == 10)
		{
			InAir = FALSE;
			Jump = 0;
		}
				Jump++;
	}
}

void DrawBullets(void)
{
	short countdraw;
	for(countdraw = 0; countdraw < MAXBULLETS; countdraw++)
	{
		if (Bullets[countdraw].NumFrame != 0)
		{
			if(Bullets[countdraw].NumFrame == 1) // Bullet moves up
			{
				dpDrawSprite(Bullets[countdraw].initSpriteID, Bullets[countdraw].box);
				Bullets[countdraw].box.top -= BULLETSPEED;
				Bullets[countdraw].box.bottom -= BULLETSPEED;
			}
	
			if(Bullets[countdraw].NumFrame == 2) // Bullet moves down
			{
				dpDrawSprite(Bullets[countdraw].initSpriteID, Bullets[countdraw].box);
				Bullets[countdraw].box.top += BULLETSPEED;
				Bullets[countdraw].box.bottom += BULLETSPEED;
			}
	
			if(Bullets[countdraw].NumFrame == 3) // Bullet moves left
			{
				dpDrawSprite(Bullets[countdraw].initSpriteID, Bullets[countdraw].box);
				Bullets[countdraw].box.right -= BULLETSPEED;
				Bullets[countdraw].box.left -= BULLETSPEED;
			}
	
			if(Bullets[countdraw].NumFrame == 4) // Bullet moves right
			{
				dpDrawSprite(Bullets[countdraw].initSpriteID, Bullets[countdraw].box);
				Bullets[countdraw].box.right += BULLETSPEED;
				Bullets[countdraw].box.left += BULLETSPEED;
			}
		}
	}


}