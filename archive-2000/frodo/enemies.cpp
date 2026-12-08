/*************************************************************

  Project Frodo
  File enemies.cpp
  
  Date Created 7-21-00
  Date Modified 7-21-00
  
  Programmer Andrew Piper

***************************************************************/

#include "main.h"

//Externs
extern Boolean Done;
extern image Title, Menu, BG;
extern short CurrentBG;
extern short counter, MaxEnemies;
extern short GameMode, BulletCount;
extern Sprite Monkey[MAXMONKEYS], Frodo_SP, Bullets[MAXBULLETS], DeadMonkey[MAXMONKEYS];
extern enemy Monkey_Stats[MAXMONKEYS];
extern hero	frodo_move;
extern short monkeyskilled;
extern short newmonkeytotal;


//Functions
void DrawEnemies(void)
{
	static short NewGuy = 0;
	short EnemyAttack = 0;
	NewGuy++;
	for (counter = 0; counter < MAXMONKEYS; counter ++)
	{
		if(Monkey_Stats[counter].Active)
		{
			if(Monkey_Stats[counter].NewMove)
			{
				EnemyAttack = (short)dpRandomNumber(1, 100);
				if(EnemyAttack <= 10)
					{
						Monkey_Stats[counter].NewMove = 0;
						Monkey[counter].goal.v = 150;
					}
			}
			else
			{
				if(Monkey[counter].box.bottom >= 391)
					Monkey_Stats[counter].NewMove = TRUE;
			}

			ChangeMonkeyDirection();
			Monkey[counter] = EnemyDirection(Monkey[counter]);
			MonkeyUpDown();
			dpDrawSprite(Monkey[counter].count + Monkey[counter].initSpriteID, Monkey[counter].box);
			Monkey[counter].count ++;
			if(Monkey[counter].count > 4)
				Monkey[counter].count = 0;
		}
		else	//For the creation of new enemies
		{
			if(NewGuy >= 25)
			{
				Monkey_Stats[counter].Active = TRUE;
				Monkey[counter].box = dpMakeRect(0, 0, MONKEY_W, MONKEY_H);
				EnemyAttack = (short)dpRandomNumber(1, 500);
				Monkey[counter].box.left += EnemyAttack;
				Monkey[counter].box.right += EnemyAttack;
				Monkey[counter].box.top += 300;
				Monkey[counter].box.bottom += 300;
				Monkey[counter].goal.v = 700;
				Monkey[counter].goal.h = 320;
				Monkey[counter].location = dpMakePoint(MONKEY_W + EnemyAttack, 400);
				NewGuy = 0;
			}
		}
	}
}
Sprite EnemyDirection(Sprite Object)
{
	if(Object.location.h < Object.goal.h) //To the left of the goal (move right)
	{
		Object.initSpriteID = 5;
		Object.location.h += Monkey_Stats[counter].speed;
		Object.box.left += Monkey_Stats[counter].speed;
		Object.box.right += Monkey_Stats[counter].speed;
	}
	else if (Object.location.h > Object.goal.h)//To the right of the goal (move left)
	{
		Object.initSpriteID = 0;
		Object.location.h -= Monkey_Stats[counter].speed;
		Object.box.left -=Monkey_Stats[counter].speed;
		Object.box.right -= Monkey_Stats[counter].speed;
	}


	if (Object.location.v > Object.goal.v)//Above the goal (move down)
	{
		Object.location.v -= Monkey_Stats[counter].speed;
		Object.box.top -= Monkey_Stats[counter].speed;
		Object.box.bottom -= Monkey_Stats[counter].speed;
	}
	else if (Object.location.v < Object.goal.v)//Below the goal (move UP)
	{
		Object.location.v += Monkey_Stats[counter].speed;
		Object.box.top += Monkey_Stats[counter].speed;
		Object.box.bottom += Monkey_Stats[counter].speed;
	}
	return (Object);
}

void DrawDeadMonkeys(void)
{
	for(counter = 0; counter < MAXMONKEYS; counter++)
	{
		if(DeadMonkey[counter].width == 1)//If the monkey has been set to draw
		{
			dpDrawSprite(DeadMonkey[counter].count + DeadMonkey[counter].initSpriteID, DeadMonkey[counter].box);
			DeadMonkey[counter].count++;
			if(DeadMonkey[counter].count == 6 || DeadMonkey[counter].count == 12)
			{
				DeadMonkey[counter].count = 0;
				DeadMonkey[counter].width = 0;
			}
		}
	}
}

