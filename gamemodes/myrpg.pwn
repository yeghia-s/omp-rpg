#include <open.mp>
#include <a_mysql>
#include <sscanf2>

// ============================================================
//  Database config
// ============================================================
#define DB_HOST     "localhost"
#define DB_USER     "yeghia"
#define DB_PASS     "Ijb5USBsfA:P"
#define DB_NAME     "rpg"

// ============================================================
//  Classes
// ============================================================
#define CLASS_CIVILIAN  0
#define CLASS_POLICE    1
#define CLASS_CRIMINAL  2

// ============================================================
//  Dialogs
// ============================================================
#define DIALOG_REGISTER     1
#define DIALOG_LOGIN        2
#define DIALOG_CLASS        3

// ============================================================
//  Player data
// ============================================================
enum E_PLAYER {
    pID,
    pCash,
    pBank,
    pScore,
    pSkin,
    pFaction,
    pAdmin,
    pClass,
    bool:pLogged,
    bool:pRegistered
}

new PlayerData[MAX_PLAYERS][E_PLAYER];
new MySQL:g_mysql;

// ============================================================
//  Forwards
// ============================================================
forward OnAccountCheck(playerid);
forward OnAccountRegister(playerid);
forward OnAccountLogin(playerid);
forward OnPlayerCommandText(playerid, cmdtext[]);

public OnGameModeInit()
{
    SetTimer("PaycheckTimer", 300000, true); // every 5 minutes
    SetGameModeText("Cops & Robbers RPG");
    AddPlayerClass(0, 1958.3783, 1343.1572, 15.3746, 269.1425, WEAPON_AK47, 100, WEAPON_COLT45, 50, 0, 0);

    g_mysql = mysql_connect(DB_HOST, DB_USER, DB_PASS, DB_NAME);
    if(mysql_errno(g_mysql) != 0) {
        print("[RPG] ERROR: Could not connect to database!");
    } else {
        print("[RPG] Database connected successfully.");
    }

    print("[RPG] Gamemode initialized.");
    return 1;
}

public OnGameModeExit()
{
    mysql_close(g_mysql);
    print("[RPG] Gamemode exiting.");
    return 1;
}

public OnPlayerConnect(playerid)
{
    print("[RPG] Player connected, checking account...");

    PlayerData[playerid][pID] = 0;
    PlayerData[playerid][pCash] = 0;
    PlayerData[playerid][pBank] = 0;
    PlayerData[playerid][pScore] = 0;
    PlayerData[playerid][pSkin] = 0;
    PlayerData[playerid][pFaction] = 0;
    PlayerData[playerid][pAdmin] = 0;
    PlayerData[playerid][pClass] = 0;
    PlayerData[playerid][pLogged] = false;
    PlayerData[playerid][pRegistered] = false;

    new name[MAX_PLAYER_NAME], query[128];
    GetPlayerName(playerid, name, sizeof(name));
    mysql_format(g_mysql, query, sizeof(query), "SELECT id FROM accounts WHERE username = '%e' LIMIT 1", name);
    mysql_tquery(g_mysql, query, "OnAccountCheck", "i", playerid);
    return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
    if(PlayerData[playerid][pLogged]) {
        SavePlayer(playerid);
    }
    return 1;
}

public OnPlayerSpawn(playerid)
{
    if(!PlayerData[playerid][pLogged]) {
        TogglePlayerSpectating(playerid, true);
        return 1;
    }
    SetPlayerHealth(playerid, 100.0);
    SetPlayerSkin(playerid, PlayerData[playerid][pSkin]);
    GivePlayerMoney(playerid, PlayerData[playerid][pCash]);
    return 1;
}

public OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    switch(dialogid) {
        case DIALOG_REGISTER: {
            if(!response) return Kick(playerid);
            if(strlen(inputtext) < 6) {
                SendClientMessage(playerid, 0xFF0000FF, "Password must be at least 6 characters.");
                ShowRegisterDialog(playerid);
                return 1;
            }
            new name[MAX_PLAYER_NAME], query[256];
            GetPlayerName(playerid, name, sizeof(name));
            mysql_format(g_mysql, query, sizeof(query),
                "INSERT INTO accounts (username, password) VALUES ('%e', SHA2('%e', 256))",
                name, inputtext);
            mysql_tquery(g_mysql, query, "OnAccountRegister", "i", playerid);
        }
        case DIALOG_LOGIN: {
            if(!response) return Kick(playerid);
            new name[MAX_PLAYER_NAME], query[256];
            GetPlayerName(playerid, name, sizeof(name));
            mysql_format(g_mysql, query, sizeof(query),
                "SELECT id, cash, bank, score, skin, faction, admin, class FROM accounts WHERE username = '%e' AND password = SHA2('%e', 256) LIMIT 1",
                name, inputtext);
            mysql_tquery(g_mysql, query, "OnAccountLogin", "i", playerid);
        }
        case DIALOG_CLASS: {
            if(!response) {
                ShowClassDialog(playerid);
                return 1;
            }
            PlayerData[playerid][pClass] = listitem;
            new query[128];
            switch(listitem) {
                case CLASS_CIVILIAN: {
                    PlayerData[playerid][pSkin] = 7;
                    SendClientMessage(playerid, 0xFFFFFFFF, "You are now a Civilian.");
                }
                case CLASS_POLICE: {
                    PlayerData[playerid][pSkin] = 280;
                    SendClientMessage(playerid, 0x0000FFFF, "You are now a Police Officer.");
                }
                case CLASS_CRIMINAL: {
                    PlayerData[playerid][pSkin] = 100;
                    SendClientMessage(playerid, 0xFF0000FF, "You are now a Criminal.");
                }
            }
            SetPlayerSkin(playerid, PlayerData[playerid][pSkin]);
            mysql_format(g_mysql, query, sizeof(query),
                "UPDATE accounts SET class=%d, skin=%d WHERE id=%d",
                PlayerData[playerid][pClass],
                PlayerData[playerid][pSkin],
                PlayerData[playerid][pID]);
            mysql_tquery(g_mysql, query, "", "");
            TogglePlayerSpectating(playerid, false);
            SpawnPlayer(playerid);
        }
    }
    return 1;
}

// ============================================================
//  Callbacks
// ============================================================
public OnAccountCheck(playerid)
{
    new rows = cache_num_rows();
    if(rows > 0) {
        PlayerData[playerid][pRegistered] = true;
        ShowLoginDialog(playerid);
    } else {
        PlayerData[playerid][pRegistered] = false;
        ShowRegisterDialog(playerid);
    }
    return 1;
}

public OnAccountRegister(playerid)
{
    new id = cache_insert_id();
    PlayerData[playerid][pID] = id;
    PlayerData[playerid][pCash] = 500;
    PlayerData[playerid][pLogged] = true;
    ShowClassDialog(playerid);
    return 1;
}

public OnAccountLogin(playerid)
{
    new rows = cache_num_rows();
    if(rows == 0) {
        SendClientMessage(playerid, 0xFF0000FF, "Wrong password. Try again.");
        ShowLoginDialog(playerid);
        return 1;
    }
    cache_get_value_name_int(0, "id", PlayerData[playerid][pID]);
    cache_get_value_name_int(0, "cash", PlayerData[playerid][pCash]);
    cache_get_value_name_int(0, "bank", PlayerData[playerid][pBank]);
    cache_get_value_name_int(0, "score", PlayerData[playerid][pScore]);
    cache_get_value_name_int(0, "skin", PlayerData[playerid][pSkin]);
    cache_get_value_name_int(0, "faction", PlayerData[playerid][pFaction]);
    cache_get_value_name_int(0, "admin", PlayerData[playerid][pAdmin]);
    cache_get_value_name_int(0, "class", PlayerData[playerid][pClass]);
    PlayerData[playerid][pLogged] = true;
    ShowClassDialog(playerid);
    return 1;
}

// ============================================================
//  Functions
// ============================================================
ShowRegisterDialog(playerid)
{
    ShowPlayerDialog(playerid, DIALOG_REGISTER, DIALOG_STYLE_PASSWORD,
        "Register", "Welcome! Please choose a password:", "Register", "Quit");
}

ShowLoginDialog(playerid)
{
    ShowPlayerDialog(playerid, DIALOG_LOGIN, DIALOG_STYLE_PASSWORD,
        "Login", "Welcome back! Enter your password:", "Login", "Quit");
}

ShowClassDialog(playerid)
{
    ShowPlayerDialog(playerid, DIALOG_CLASS, DIALOG_STYLE_LIST,
        "Choose Your Class",
        "Civilian\nPolice Officer\nCriminal",
        "Select", "");
}

SavePlayer(playerid)
{
    new query[256];
    mysql_format(g_mysql, query, sizeof(query),
        "UPDATE accounts SET cash=%d, bank=%d, score=%d, skin=%d, class=%d WHERE id=%d",
        PlayerData[playerid][pCash],
        PlayerData[playerid][pBank],
        PlayerData[playerid][pScore],
        PlayerData[playerid][pSkin],
        PlayerData[playerid][pClass],
        PlayerData[playerid][pID]);
    mysql_tquery(g_mysql, query, "", "");
}

public OnPlayerCommandText(playerid, cmdtext[])
{
    new params[64];

    if(!strcmp(cmdtext, "/stats", true)) {
        new str[256], name[MAX_PLAYER_NAME], classname[16];
        GetPlayerName(playerid, name, sizeof(name));
        switch(PlayerData[playerid][pClass]) {
            case CLASS_CIVILIAN: classname = "Civilian";
            case CLASS_POLICE:   classname = "Police";
            case CLASS_CRIMINAL: classname = "Criminal";
        }
        format(str, sizeof(str),
            "| Stats for %s |\nClass: %s\nCash: $%d\nBank: $%d\nScore: %d",
            name, classname,
            PlayerData[playerid][pCash],
            PlayerData[playerid][pBank],
            PlayerData[playerid][pScore]);
        ShowPlayerDialog(playerid, 999, DIALOG_STYLE_MSGBOX, "Stats", str, "Close", "");
        return 1;
    }

    if(sscanf(cmdtext, "s[32]S()[64]", cmdtext, params)) {}

    if(!strcmp(cmdtext, "/deposit", true)) {
        new amount;
        if(sscanf(params, "i", amount))
            return SendClientMessage(playerid, 0xFFFFFFFF, "Usage: /deposit [amount]");
        if(amount <= 0)
            return SendClientMessage(playerid, 0xFF0000FF, "Amount must be positive.");
        if(PlayerData[playerid][pCash] < amount)
            return SendClientMessage(playerid, 0xFF0000FF, "You don't have that much cash.");
        PlayerData[playerid][pCash] -= amount;
        PlayerData[playerid][pBank] += amount;
        GivePlayerMoney(playerid, -amount);
        new str[64];
        format(str, sizeof(str), "Deposited $%d. Bank balance: $%d.", amount, PlayerData[playerid][pBank]);
        SendClientMessage(playerid, 0x00FF00FF, str);
        return 1;
    }

    if(!strcmp(cmdtext, "/withdraw", true)) {
        new amount;
        if(sscanf(params, "i", amount))
            return SendClientMessage(playerid, 0xFFFFFFFF, "Usage: /withdraw [amount]");
        if(amount <= 0)
            return SendClientMessage(playerid, 0xFF0000FF, "Amount must be positive.");
        if(PlayerData[playerid][pBank] < amount)
            return SendClientMessage(playerid, 0xFF0000FF, "You don't have that much in the bank.");
        PlayerData[playerid][pBank] -= amount;
        PlayerData[playerid][pCash] += amount;
        GivePlayerMoney(playerid, amount);
        new str[64];
        format(str, sizeof(str), "Withdrew $%d. Bank balance: $%d.", amount, PlayerData[playerid][pBank]);
        SendClientMessage(playerid, 0x00FF00FF, str);
        return 1;
    }

    if(!strcmp(cmdtext, "/givemoney", true)) {
        if(PlayerData[playerid][pAdmin] < 1)
            return SendClientMessage(playerid, 0xFF0000FF, "You are not an admin.");
        new targetid, amount;
        if(sscanf(params, "ui", targetid, amount))
            return SendClientMessage(playerid, 0xFFFFFFFF, "Usage: /givemoney [playerid] [amount]");
        if(!IsPlayerConnected(targetid))
            return SendClientMessage(playerid, 0xFF0000FF, "Player not connected.");
        PlayerData[targetid][pCash] += amount;
        GivePlayerMoney(targetid, amount);
        new str[64];
        format(str, sizeof(str), "You gave $%d to player %d.", amount, targetid);
        SendClientMessage(playerid, 0x00FF00FF, str);
        format(str, sizeof(str), "An admin gave you $%d.", amount);
        SendClientMessage(targetid, 0x00FF00FF, str);
        return 1;
    }

    return 0;
}

forward PaycheckTimer();
public PaycheckTimer()
{
    new str[64];
    for(new i = 0; i < MAX_PLAYERS; i++) {
        if(!IsPlayerConnected(i)) continue;
        if(!PlayerData[i][pLogged]) continue;
        new amount;
        switch(PlayerData[i][pClass]) {
            case CLASS_CIVILIAN: amount = 500;
            case CLASS_POLICE:   amount = 750;
            case CLASS_CRIMINAL: amount = 400;
        }
        PlayerData[i][pCash] += amount;
        GivePlayerMoney(i, amount);
        format(str, sizeof(str), "Paycheck received: $%d.", amount);
        SendClientMessage(i, 0xFFFF00FF, str);
    }
}
