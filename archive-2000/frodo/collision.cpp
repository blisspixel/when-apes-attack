/*************************************************************

  Project Frodo
  File collision.cpp
  
  Date Created 7-24-00
  Date Modified 7-24-00
  
  Programmer Andrew Piper

***************************************************************/

#include"main.h"

extern Boolean Done;
extern image Title, Menu, BG, GameOver;
extern short CurrentBG;
extern short counter, MaxEnemies;
extern short GameMode, BulletCount;
extern Sprite Monkey[MAXMONKEYS], Frodo_SP, Bullets[MAXBULLETS], DeadMonkey[MAXMONKEYS];
extern enemy Monkey_Stats[MAXMONKEYS];
extern hero	frodo_move;
extern short soundID[4];
extern short monkeyskilled;

void ChangeMonkeyDirection(void)
{
	if (Monkey[counter].initSpriteID == 0)
		Monkey[counter].goal.h = 100;
	else
		Monkey[counter].goal.h = 630;
}

void MonkeyUpDown(void)
{
	if (Monkey[counter].box.bottom <= 150)
	{
		Monkey[counter].goal.v = 700;
		Monkey[counter].box.bottom += Monkey_Stats[counter].speed;
		Monkey[counter].box.top += Monkey_Stats[counter].speed;
	}
	else if(Monkey[counter].box.bottom >= 400)
	{
		Monkey[counter].box.bottom -= Monkey_Stats[counter].speed;
		Monkey[counter].box.top -= Monkey_Stats[counter].speed;
	}
}

void HeroCollideWithBarriers(void)
{
	if(Frodo_SP.box.right >= 630)
	{
		Frodo_SP.box.right -= 10;
		Frodo_SP.box.left -= 10;
	}

	if(Frodo_SP.box.right <= 100)
	{
		Frodo_SP.box.right += 10;
		Frodo_SP.box.left += 10;
	}
	if(Frodo_SP.box.bottom >= 400)
	{
		Frodo_SP.box.bottom -= 20;
		Frodo_SP.box.top -= 20;
	}


}

void BulletCollideWithMonkey(void)
{
	short i, j;
	for(i = 0; i < MAXBULLETS; i++)
	{
		for(j = 0; j < MAXMONKEYS; j++)
		{
			if(Bullets[i].box.top > Monkey[j].box.top
			&& Bullets[i].box.bottom < Monkey[j].box.bottom) // If it is in range on top and bottom to hit the monkey
			{
				if(Bullets[i].box.right > Monkey[j].box.left 
				&& Bullets[i].box.left > Monkey[j].box.left
				&& Bullets[i].box.right < Monkey[j].box.right
				&& Bullets[i].box.left < Monkey[j].box.right)
					{
						DeadMonkey[j].box = dpMakeRect(Monkey[j].box.left, Monkey[j].box.top, Monkey[j].box.left + 55, Monkey[j].box.top + 90);
						if(Monkey[j].initSpriteID == 0)
							DeadMonkey[j].count = 0;
						else
							DeadMonkey[j].count = 7;
						DeadMonkey[j].width = 1;
						Bullets[i].NumFrame = 0;
						Monkey_Stats[j].Active = FALSE;
						Bullets[i].box = dpMakeRect(0,0,8,8);
						dpPlaySound(soundID[0]);
						Monkey[j].box = dpMakeRect(0, 0, MONKEY_W, MONKEY_H);
						frodo_move.kills++;
					}
			}
		}
	}
}

void MonkeyHitFrodo(void)
{
	if(frodo_move.hit_delay == 0)
	{
		for(counter = 0; counter < MAXMONKEYS; counter++)
		{
			if(Monkey[counter].box.right > Frodo_SP.box.left 
			&& Monkey[counter].box.left < Frodo_SP.box.left)
			{
				if((Monkey[counter].box.top > Frodo_SP.box.top
				    && Monkey[counter].box.top < Frodo_SP.box.bottom)
				|| (Monkey[counter].box.bottom < Frodo_SP.box.bottom
			    	&& Monkey[counter].box.bottom > Frodo_SP.box.top))
				{
					dpPlaySound(soundID[2]);
					frodo_move.hit_delay++;
					frodo_move.health -= 10;
					if(frodo_move.health == 0)
					{
						frodo_move.health = 100;
						frodo_move.lives--;
						if(frodo_move.lives == 0)
						{
							dpDrawImage(GameOver.id, GameOver.box);
							dpBitBlit();
							Wait(1500);
							Done = TRUE;
						}
					}
				}
			}
		}
	}
	else
	{
		frodo_move.hit_delay++;
		if(frodo_move.hit_delay == 20)
			frodo_move.hit_delay = 0;
	}
}