/*************************************************************

  Project Frodo
  File Main.h
  
  Date Created 7-21-00
  Date Modified 7-21-00
  
  Programmer Andrew Piper

***************************************************************/

//Includes
#include"GameWorkshop.h"

//Defines
//Monkey
#define MONKEY_H 91
#define MONKEY_W 81
#define MONKEY_MOVE_LEFT 0
#define MONKEY_MOVE_LEFT 5
#define MAXMONKEYS 5
#define MAXBULLETS 3
#define BULLETSPEED 50

//Typedefs

typedef struct Sprite
{
	Point location;
	short width;
	short height;
	short initSpriteID;
	short curFrame;
	short NumFrame;
	Rect box;
	Point goal;
	short count;
}Sprite;


typedef struct hero
{
	short health;
	short hit_delay;
	short lives;
	short speed;
	short kills;
}hero;

typedef struct enemy
{
	short hp;
	short attack;
	short speed;
	Boolean NewMove;
	Boolean Active;
}enemy;

typedef struct weapon
{
	short attack;
	short ammo;
	short range;
	bool have;
}weapon;

typedef struct image
{
	Rect box;
	short id;
}image;

//Prototypes
void Initilize(void);
void DrawTitle(void);
void Wait(int time);
void DrawMenu(void);
void DrawBG(short i);
void Game(void);
void Pause(void);
Sprite EnemyDirection(Sprite Object);
void DrawEnemies(void);
short EnemyPoint(short steps, short speed, Boolean direction);
void ChangeMonkeyDirection(void);
void MonkeyUpDown(void);
void HeroMovement(void);
void DrawHero(void);
void HeroCollideWithBarriers(void);
void DrawBullets(void);
void BulletCollideWithMonkey(void);
void MonkeyHitFrodo(void);
void DrawDeadMonkeys(void);
void DrawStats(void);
void Level(void);
void DrawCredits(void);
void DrawControls(void);
