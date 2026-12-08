/*************************************************************
																			  NS
  Project Frodo                                                   |     |
  File weapons.cpp
  
  Date Created 7-21-00                               \                 /
  Date Modified 7-24-00									\         /
																				__
  Programmer:  Nick Seal										|

***************************************************************/

#include "main.h"


{
															//WEAPON STATS/ACTIONS
//Pistol attributes
	weapon Pistol;
	Pistol.attack = 5;
	Pistol.ammo = 101;
	Pistol.range = 400;
	bool Pistol.have;
    Pistol.have = (TRUE);
	
	//Pistol Actions
	{
		if dpGetUserInput = (KEYCODE_Fire);
			(Pistol.ammo -1)
			//dpLoadImage(long resID, String filename(Pistol_Bullet)); 
			//Send Pistol_Bullet across screen at a given rate
	}

//Shotgun Stats
	weapon Shotgun;
	Shotgun.attack = 10;
	Shotgun.ammo = 50;
	Shotgun.range = 500;
	bool Shotgun.have;
	Shotgun.have = (FALSE);

	//Shotgun Actions
	{
		if dpGetUserInput = (KEYCODE_Fire) while the Shotgun is on 
			//(Shotgun.ammo -1)
			//dpLoadImage(long resID, String filename(Shotgun_Bullet)); 
			//Send Shotgun_Bullet across screen at a given rate
	}

//Minigun Stats
	weapon Minigun;
	Minigun.attack = 4;
	Minigun.ammo = 300;
	Minigun.range = 500;
	bool Minigun.have;
	Minigun.have = (FALSE);

	//Minigun Actions
	
	{
		if dpGetUserInput = (KEYCODE_FIRE while the Minigun is on 
			//(Minigun.ammo -1)
		//dpLoadImage(long resID, String filename(Minigun_Bullet)); 
			//Send Minigun_Bullet across screen at a given rate
	}

	//Lasergun Stats
	weapon Lasergun;
	Lasergun.attack = 6;
	Lasergun.ammo = 999;
	Lasergun.range = 400;
	bool Lasergun.have;
	Lasergun.have = (FALSE);

	//Lasergun Actions
	
	{
	//	if dpGetUserInput = (KEYCODE_Attack while the Lasergun is on 
			//(Lasergun.ammo -1)
			//dpLoadImage(long resID, String filename(Laser_Bullet)); 
			//Send Laser_Bullet across screen at a given rate
	}



													//CHANGE WEAPONS WITH NUM KEYS
	
		if dpGetUserInput = (KEYCODE_1)
		{
		if Pistol.have = (TRUE);
		//USe pistol

	}

		if dpGetUserInput = (KEYCODE_2)
	{
	if	Shotgun.have = (True);
	//Use  Shotgun
	}


			if dpGetUserInput = (KEYCODE_3)
	{
	if	Minigun.have = (True);
		//Use minigun
	}


			if dpGetUserInput = (KEYCODE_4)
	{
		if Lasergun.have = (True);
		//Use Laser gun
	}




}