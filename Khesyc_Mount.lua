-- ****************************************************************************************************
-- Change Log:
-- Version 4.0.261013
-- 
-- 2023-10-13
-- Updated interface number for 12.1.5
--
-- 2026-07-17
-- Updated interface number for 12.0.7
--
-- 2026-01-20
-- Updated interface number for Midnight!
--
-- 2025-12-23
-- Small update to resolve joint mounts not working as expected.
--
-- 2025-08-16
-- Added exception for Dimensius the All-Devouring
--
-- 2025-08-08
-- Updated Exceptions list to account for the Rasha'nan fight in the Dawnbreaker dungeon
--
-- 2025-08-05
-- Updated interface number for 11.2.0
--
-- 2025-07-30
-- Lots and lots and LOTS of back-end updates and rework. This code is a mess, clearly I'm a data guy
-- and not a programmer.
-- Updated to use macros instead of an additional UI element.
-- Removed additional UI element and related layout options.
-- Updated slash commands to use uniform "/km" with different msg commands.
-- Removed keybindings settings.
-- Removed a bunch of old comments from the change log.
-- 
-- 2025-03-15
-- Updated interface number for 11.1.0 - I know, I'm late...
-- 
-- 2024-10-25
-- Updated interface number for 11.0.5
--
-- 2024-08-13
-- Updated interface number for 11.0.2
-- Updated GetAddonMetadata -> C_AddOns.GetAddonMetadata
--
-- 2024-07-28
-- Found a fix to the 11.0 Settings API update thanks to Tealc_1899 on CurseForge.
-- Removed speed-o-meter feature as it wasn't working with Dragonriding and there are better solutions.
-- Changed "Minimal" layout option to "Off"
-- Enabled Alt key modifier to trigger pitch lock/release (this was always in the code, just disabled)
-- Set pitch lock to 6 degrees while Skyriding.
-- 
-- 2024-07-25
-- Updated interface number for 11.0.0
-- Disabled Blizzard Options UI to prevent constant errors
--
-- 2024-01-24
-- Made a better fix for the Tindral Sageswift encounter that will set us up for a better product in the
--   future
--
-- 2024-01-19
-- Corrected a bug in the new logic that prevented correct mount summoning during Tindral Sageswift encounter
--
-- 2024-01-03
-- Updated interface number for 10.2.5
-- Added initial support for dynamic flying. Use new /kmdyn command to enable/disable dynamic flight
-- ****************************************************************************************************

local km_debug = false;
SLASH_KHESYCMOUNT1 = "/km";
SlashCmdList["KHESYCMOUNT"] = function(msg)
	if (msg == "settings") then
		KhesycMountSettingsOpen();

	elseif (msg == "tips") then
		if km_Tips:IsVisible() then
			km_Tips:Hide();
		else
			km_Tips:Show();
		end

	elseif (msg == "reload") then
		KhesycMountReload();

	elseif (msg == "debug") then
		if (km_debug) then
			print("Khes'yc Mount - Debug Mode: Disabled");
			km_debug = false;
		else
			print("Khes'yc Mount - Debug Mode: Enabled");
			km_debug = true;
		end

	elseif (msg == "macro") then
		KhesycMountCreateMacro();
		PickupMacro(GetMacroIndexByName("km_mount"));

	elseif (msg ~= nil and msg ~= "") then
		print("Khes'yc Mount - Command Unknown: " .. msg);

	elseif (UnitAffectingCombat("player")) then
		C_MountJournal.SummonByID(0);

	else
	   KhesycMountUpdateMacro();
	end
end

--declarations
local addon = ...;
local addonTitle = C_AddOns.GetAddOnMetadata(addon, "Title");
local addonVersion = C_AddOns.GetAddOnMetadata(addon, "Version");
local mountJournal = {};
local names = {};
local nameKey = {};
local icons = {};
local maxInd = 1;
local listInd = 1;
local km_list = {};
local hasVashjir = 0;
local lastDryTime = GetTime();
local typeOption = "flying";
local effect = "mount";
local longNames = {};
local travelFormSpellInfo = C_Spell.GetSpellInfo(783);
local soarSpellInfo = C_Spell.GetSpellInfo(381322);
local driveSpellInfo = C_Spell.GetSpellInfo(1215279);
local macroTitle = "# Auto-created by Khes'yc Mount\n";
local macroDruid = "/cancelform\n";
local macroText = "/km\n/run C_MountJournal.SummonByID(0);";

--Create the Blizzard addon option frame
	local panel = CreateFrame("Frame", addonTitle .. "BlizzOptions");
	panel.name = addonTitle;
	local category, _ = Settings.RegisterCanvasLayoutCategory(panel, addonTitle);
	Settings.RegisterCategory(category);

	local fs = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge");
	fs:SetPoint("TOPLEFT", 10, -15);
	fs:SetJustifyH("LEFT");
	fs:SetJustifyV("TOP");
	fs:SetText(addonTitle);

	local st = panel:CreateFontString(nil, "OVERLAY", "SystemFont_Outline");
	st:SetPoint("TOPLEFT", 10, -48);
	st:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT", 10, -80);
	st:SetJustifyH("LEFT");
	st:SetJustifyV("TOP");
	st:SetText("Please consider supporting this and our other projects at www.khesyc.com via Patreon at www.patreon.com/khesyc or Venmo at @Khesyc.");

	local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate");
	button:SetText("Open Settings");
	button:SetWidth(128);
	button:SetPoint("TOPLEFT", 10, -85);
	button:SetScript('OnClick', function()
		while CloseWindows() do end;
		KhesycMountSettingsOpen();
	end);

--Create event handler frame
	local km_Event = CreateFrame("frame", "km_Event");
	km_Event:RegisterEvent("VARIABLES_LOADED");
	km_Event:RegisterEvent("MOUNT_JOURNAL_USABILITY_CHANGED");
	km_Event:RegisterEvent("NEW_MOUNT_ADDED");

	km_Event:SetScript("OnEvent", function(self, event, ...)
		if (event == "VARIABLES_LOADED") then
			KhesycMountInit();
			KhesycMountBuild();
			KhesycMountCheckVersion();
			km_Tips.km_Version:SetText("v. " .. addonVersion);
		elseif (event == "MOUNT_JOURNAL_USABILITY_CHANGED") then
			if (not IsSubmerged()) then lastDryTime = GetTime() end
		elseif (event == "NEW_MOUNT_ADDED") then
			KhesycMountReload();
		end
	end);

function KhesycMountBuild()
	KhesycMountSetup();
	KhesycMountSetBackdrops();
end

function KhesycMountCheckVersion()
	if (km_version < addonVersion) then
		km_Tips:Show();
		km_version = addonVersion;
	end
end

function KhesycMountSetup()
	for i = 1, #names do names[i] = nil end
	for i = 1, #nameKey do nameKey[i] = nil end
	for i = 1, #mountJournal do mountJournal[i] = nil end
	maxInd = 1;

	local mounts = C_MountJournal.GetMountIDs();
	
	for i = 1, #mounts do
		local _, _, _, _, _, _, _, isFactionSpecific, faction, hideOnChar, isCollected, _ = C_MountJournal.GetMountInfoByID(mounts[i]);
		
		if
			isCollected
			and (not hideOnChar)
			and (
				(not isFactionSpecific)
				or (
					(faction == 1)
					--this returns the English name first and the local name second, so language is not an issue here
					and (UnitFactionGroup("player") == "Alliance")
				)
				or (
					(faction == 0)
					--this returns the English name first and the local name second, so language is not an issue here
					and (UnitFactionGroup("player") == "Horde")
				)
			) then
			
			if mounts[i] == 373 then
				hasVashjir = 1;
			end

			local mountName = GetMountName(mounts[i]);

			names[maxInd] = mountName;
			nameKey[mountName] = maxInd;
			_, _, icons[mounts[i]] = C_MountJournal.GetMountInfoByID(mounts[i]);

			local mountEntry = {};
			mountEntry["id"] = mounts[i];
			mountEntry["ind"] = maxInd;
			mountEntry["name"] = GetMountName(mounts[i]);
			_, _, mountEntry["icon"] = C_MountJournal.GetMountInfoByID(mounts[i]);
			mountJournal[maxInd] = mountEntry;

			maxInd = maxInd + 1;
		end
	end

	local _, _, classId = UnitClass("player");
	if (km_debug) then print("isDruid: " .. (classId == 11 and "true" or "false")) end
	if (classId == 11) then --class is Druid - add Travel Form option
		names[maxInd] = travelFormSpellInfo["name"];
		nameKey[travelFormSpellInfo["name"]] = maxInd;
		local mountEntry = {};
		mountEntry["id"] = -1;
		mountEntry["ind"] = maxInd;
		mountEntry["name"] = travelFormSpellInfo["name"];
		mountEntry["icon"] = travelFormSpellInfo["iconID"];
		mountJournal[maxInd] = mountEntry;

		maxInd = maxInd + 1;
	else
		macroDruid = "";
	end

	local _, _, raceId = UnitRace("player");
	if (km_debug) then print("isDracthyr: " .. (raceId == 52 and "true" or "false")) end
	if (raceId == 52 or raceId == 70) then --race is Dracthyr - add Soar option
		names[maxInd] = soarSpellInfo["name"];
		nameKey[soarSpellInfo["name"]] = maxInd;
		local mountEntry = {};
		mountEntry["id"] = -2;
		mountEntry["ind"] = maxInd;
		mountEntry["name"] = soarSpellInfo["name"];
		mountEntry["icon"] = soarSpellInfo["iconID"];
		mountJournal[maxInd] = mountEntry;

		maxInd = maxInd + 1;
	end

	local hasDrive = IsPlayerSpell(1215279);
	if (km_debug) then print("hasDrive: " .. (hasDrive and "true" or "false")) end
	if (hasDrive) then --player has D.R.I.V.E. unlocked - add G-99 Breakneck
		names[maxInd] = driveSpellInfo["name"];
		nameKey[driveSpellInfo["name"]] = maxInd;
		local mountEntry = {};
		mountEntry["id"] = -3;
		mountEntry["ind"] = maxInd;
		mountEntry["name"] = driveSpellInfo["name"];
		mountEntry["icon"] = 6383558; -- icon changes when you're not in Undermine, so this is hard-coded
		mountJournal[maxInd] = mountEntry;

		maxInd = maxInd + 1;
	end

	table.sort(names);
end

function KhesycMountReload()
	km_Settings:Hide();
	KhesycMountSetup();
end

function KhesycMountSetBackdrops()
	local backdrop = {
		bgFile = "Interface/BUTTONS/WHITE8X8",
		edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
		tile = true,
		edgeSize = 16,
		tileSize = 16,
		insets = {
		left = 0,
		right = 0,
		top = 0,
		bottom = 0,
		},
	}
	km_Settings:SetBackdrop(backdrop);
	km_Settings:SetBackdropColor(0, 0, 0, .5);
	km_Type:SetBackdrop(backdrop);
	km_Type:SetBackdropColor(0, 0, 0, .5);
	km_Categories:SetBackdrop(backdrop);
	km_Categories:SetBackdropColor(0, 0, 0, 1);
	km_DisplayMounts:SetBackdrop(backdrop);
	km_DisplayMounts:SetBackdropColor(0, 0, 0, .5);
	km_Tips:SetBackdrop(backdrop);
	km_Tips:SetBackdropColor(0, 0, 0, .75);
	km_DisplayMounts.ModelPreview:SetBackdrop(backdrop);
	km_DisplayMounts.ModelPreview:SetBackdropColor(0, 0, 0, .75);
end

function KhesycMountInit()
	if (km_ground == nil) then km_ground = {0} end
	if (km_flying == nil) then km_flying = {0} end
	if (km_gparty == nil) then km_gparty = {0} end
	if (km_fparty == nil) then km_fparty = {0} end
	if (km_vendor == nil) then km_vendor = {0} end
	if (km_swim == nil) then km_swim = {0} end
	if (km_qiraj == nil) then km_qiraj = {0} end
	if (km_maw == nil) then km_maw = {0} end
	if (km_goblin == nil) then km_goblin = {0} end
	if (km_version == nil) then km_version = "0.0.0" end

	longNames["ground"] = "Ground";
	longNames["flying"] = "Flying";
	longNames["gparty"] = "Group Ground";
	longNames["fparty"] = "Group Flying";
	longNames["vendor"] = "Vendor";
	longNames["swim"] = "Swimming";
	longNames["qiraj"] = "Ahn'Qiraj";
	longNames["maw"] = "The Maw";
	longNames["goblin"] = "The Undermine";
end

function KhesycMountSettingsOpen()
	if km_Settings:IsVisible() then
		km_Settings:Hide();
		km_Categories:Hide();
	else
		if (#names < 1) then KhesycMountReload(); end
		km_Settings:Show();
		KhesycMountUpdateTypeOption(typeOption);
	end
end

function KhesycMountTypesOpen()
	if km_Categories:IsVisible() then
		km_Categories:Hide();
		km_DisplayMounts:Show();
	else
		km_Categories:Show();
		km_DisplayMounts:Hide();
	end
end

function KhesycMountUpdateTypeOption(newType)
	typeOption = newType;

	km_Type.Label:SetText(longNames[newType]);

	if (effect ~= "add") then
		listInd = 1;
		KhesycMountSetMountList();
		KhesycMountUpdateMountList();
	end
	if (km_debug) then print("Updated Type: ".. typeOption); end
end

function KhesycMountSetMountList()
	if (typeOption == "ground") then
		km_list = km_ground;
	elseif (typeOption == "flying") then
		km_list = km_flying;
	elseif (typeOption == "gparty") then
		km_list = km_gparty;
	elseif (typeOption == "fparty") then
		km_list = km_fparty;
	elseif (typeOption == "vendor") then
		km_list = km_vendor;
	elseif (typeOption == "swim") then
		km_list = km_swim;
	elseif (typeOption == "qiraj") then
		km_list = km_qiraj;
	elseif (typeOption == "maw") then
		km_list = km_maw;
	elseif (typeOption == "goblin") then
		km_list = km_goblin;
	end
end

function KhesycMountUpdateMountList()
	if (effect == "add") then
		KhesycMountSetMount(km_DisplayMounts.pos_01, IsJointMount(mountJournal[nameKey[km_list[listInd]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_02, IsJointMount(mountJournal[nameKey[km_list[listInd + 1]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_03, IsJointMount(mountJournal[nameKey[km_list[listInd + 2]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_04, IsJointMount(mountJournal[nameKey[km_list[listInd + 3]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_05, IsJointMount(mountJournal[nameKey[km_list[listInd + 4]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_06, IsJointMount(mountJournal[nameKey[km_list[listInd + 5]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_07, IsJointMount(mountJournal[nameKey[km_list[listInd + 6]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_08, IsJointMount(mountJournal[nameKey[km_list[listInd + 7]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_09, IsJointMount(mountJournal[nameKey[km_list[listInd + 8]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_10, IsJointMount(mountJournal[nameKey[km_list[listInd + 9]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_11, IsJointMount(mountJournal[nameKey[km_list[listInd + 10]]]["id"]));
		KhesycMountSetMount(km_DisplayMounts.pos_12, IsJointMount(mountJournal[nameKey[km_list[listInd + 11]]]["id"]));
	else
		KhesycMountSetMount(km_DisplayMounts.pos_01, IsJointMount(km_list[listInd]));
		KhesycMountSetMount(km_DisplayMounts.pos_02, IsJointMount(km_list[listInd + 1]));
		KhesycMountSetMount(km_DisplayMounts.pos_03, IsJointMount(km_list[listInd + 2]));
		KhesycMountSetMount(km_DisplayMounts.pos_04, IsJointMount(km_list[listInd + 3]));
		KhesycMountSetMount(km_DisplayMounts.pos_05, IsJointMount(km_list[listInd + 4]));
		KhesycMountSetMount(km_DisplayMounts.pos_06, IsJointMount(km_list[listInd + 5]));
		KhesycMountSetMount(km_DisplayMounts.pos_07, IsJointMount(km_list[listInd + 6]));
		KhesycMountSetMount(km_DisplayMounts.pos_08, IsJointMount(km_list[listInd + 7]));
		KhesycMountSetMount(km_DisplayMounts.pos_09, IsJointMount(km_list[listInd + 8]));
		KhesycMountSetMount(km_DisplayMounts.pos_10, IsJointMount(km_list[listInd + 9]));
		KhesycMountSetMount(km_DisplayMounts.pos_11, IsJointMount(km_list[listInd + 10]));
		KhesycMountSetMount(km_DisplayMounts.pos_12, IsJointMount(km_list[listInd + 11]));
	end
end

function KhesycMountSetMount(asset, mountId)
	if (mountId == nil) then
		asset.Label:SetText("");
		asset.Icon:Hide();
	elseif (mountId == 0) then
		asset.Label:SetText("(none)");
		asset.Icon:Hide();
	elseif (mountId < 0) then
		local name = "";
		if (mountId == -1) then
			name = C_Spell.GetSpellInfo(783)["name"];
		elseif (mountId == -2) then
			name = C_Spell.GetSpellInfo(381322)["name"];
		elseif (mountId == -3) then
			name = C_Spell.GetSpellInfo(1215279)["name"];
		end
		asset.Label:SetText(mountJournal[nameKey[name]]["name"]);
		asset.Icon:SetNormalTexture(mountJournal[nameKey[name]]["icon"]);
		asset.Icon:Show();
	elseif (mountId ~= nil) then
		local name = GetMountName(mountId);
		
		asset.Label:SetText(name);
		if (mountJournal[nameKey[name]] == nil) then KhesycMountReload(); end
		asset.Icon:SetNormalTexture(mountJournal[nameKey[name]]["icon"]);
		asset.Icon:Show();
	else
		asset.Label:SetText("");
		asset.Icon:Hide();
	end
end

function KhesycMountScrollMountList(scrollAmt)
	listInd = listInd + scrollAmt;
	if (listInd < 1) then listInd = 1 end
	if (listInd > #km_list) then listInd = #km_list end

	KhesycMountUpdateMountList();
end

function KhesycMountChangeSelection(sel)
	if (sel == "add") then
		km_DisplayMounts.Add:Hide();
		km_DisplayMounts.Drop:Hide();
		km_DisplayMounts.Done:Show();

		effect = "add";
		KhesycMountReload();
		km_Settings:Show();
		km_list = names;
	elseif (sel == "drop") then
		km_DisplayMounts.Add:Hide();
		km_DisplayMounts.Drop:Hide();
		km_DisplayMounts.Done:Show();

		effect = "drop";
		KhesycMountSetMountList();
		km_Settings:Show();
	else
		km_DisplayMounts.Add:Show();
		km_DisplayMounts.Drop:Show();
		km_DisplayMounts.Done:Hide();

		effect = "mount";
		KhesycMountSetMountList();
	end

	listInd = 1;
	KhesycMountUpdateMountList();
end

function KhesycMountRun(pos)
	if (effect == "add") then
		local addAt;
		if (nameKey[km_list[pos + listInd - 1]] ~= nil) then
			if (typeOption == "ground") then
				if (km_ground[1] == 0) then
					addAt = 1;
				else
					addAt = #km_ground + 1;
				end
				km_ground[addAt] = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
			elseif (typeOption == "flying") then
				if (km_flying[1] == 0) then
					addAt = 1;
				else
					addAt = #km_flying + 1;
				end
				km_flying[addAt] = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
			elseif (typeOption == "gparty") then
				if (km_gparty[1] == 0) then
					addAt = 1;
				else
					addAt = #km_gparty + 1;
				end
				km_gparty[addAt] = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
			elseif (typeOption == "fparty") then
				if (km_fparty[1] == 0) then
					addAt = 1;
				else
					addAt = #km_fparty + 1;
				end
				km_fparty[addAt] = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
			elseif (typeOption == "vendor") then
				if (km_vendor[1] == 0) then
					addAt = 1;
				else
					addAt = #km_vendor + 1;
				end
				km_vendor[addAt] = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
			elseif (typeOption == "swim") then
				if (km_swim[1] == 0) then
					addAt = 1;
				else
					addAt = #km_swim + 1;
				end
				km_swim[addAt] = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
			elseif (typeOption == "qiraj") then
				if (km_qiraj[1] == 0) then
					addAt = 1;
				else
					addAt = #km_qiraj + 1;
				end
				km_qiraj[addAt] = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
			elseif (typeOption == "maw") then
				if (km_maw[1] == 0) then
					addAt = 1;
				else
					addAt = #km_maw + 1;
				end
				km_maw[addAt] = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
			elseif (typeOption == "goblin") then
				if (km_goblin[1] == 0) then
					addAt = 1;
				else
					addAt = #km_goblin + 1;
				end
				km_goblin[addAt] = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
			end
			print('Mount "' .. km_list[pos + listInd - 1] .. '" added to "' .. longNames[typeOption] .. '"');
		end
	elseif (effect == "drop") then
		if (km_list[pos + listInd - 1] ~= nil) then
			table.remove(km_list, pos + listInd -1);
			
			KhesycMountSetMountList();
			KhesycMountUpdateMountList();
		end
	else
		if (km_list[pos + listInd - 1] ~= nil) then
			C_MountJournal.SummonByID(IsJointMount(km_list[pos + listInd - 1]));
			KhesycMountSettingsOpen();
		end
	end
end

function KhesycMountIsMounted()
	return (
		(IsMounted())
		or (
				classId == 11
				and (
					GetShapeshiftFormID() == 4
					or GetShapeshiftFormID() == 27
					or GetShapeshiftFormID() == 29
				)
		)
		or (AuraUtil.FindAuraByName("Soar", "player") ~= nil)
	);
end

function GetMountName(id)
	if (id == nil) then
		return "";
	elseif (id == 0) then
		return "(none)";
	elseif (id == -1) then
		return travelFormSpellInfo["name"];
	elseif (id == -2) then
		return soarSpellInfo["name"];
	elseif (id == -3) then
		return driveSpellInfo["name"];
	else
		local mountName = C_MountJournal.GetMountInfoByID(IsJointMount(id));
		return mountName;
	end
end

function IsJointMount(id)
	local r;

	if (id == 240 or id == 275) then
		--Mekgineer's Chopper (Alliance) = 275
		--Mechano-Hog (Horde) = 240
		r = ResolveJointMount(275, 240);
	elseif (id == 679 or id == 678) then
		--Chauffered Mekgineer's Chopper (Alliance) = 679
		--Chauffered Mechano-Hog (Horde) = 678
		r = ResolveJointMount(679, 678);
	elseif (id == 1246 or id == 1245) then
		--Ironclad Frostpaw (Alliance) = 1246
		--Bloodflank Charger (Horde) = 1245
		r = ResolveJointMount(1246, 1245);
	else
		r = id;
	end

	return r;
end

function ResolveJointMount(alliance, horde)
	if (UnitFactionGroup("player") == "Alliance") then
		return alliance;
	else
		return horde;
	end
end

function IsInVashjir()
	return (
		GetRealZoneText() == "Shimmering Expanse"
		or GetRealZoneText() == "Kelp'thar Forest"
		or GetRealZoneText() == "Abyssal Depths"
		or GetRealZoneText() == "Vashj'ir"
	);
end

function IsInAhnQiraj()
	return GetRealZoneText() == "Ahn'Qiraj";
end

function IsInMaw()
	return GetRealZoneText() == "The Maw";
end

function IsInUndermine()
	return (
		GetRealZoneText() == "Undermine"
		or GetRealZoneText() == "Liberation of Undermine"
	);
end

function ResolveArea()
	if IsInMaw() and (#km_maw > 0) and (km_maw[1] ~= 0) then
		if (km_debug) then print("Resolve Mount: Is In The Maw"); end
		return "/cast " .. GetMountName(km_maw[math.random(1, #km_maw)]);
	elseif IsInAhnQiraj() and (#km_qiraj > 0) and (km_qiraj[1] ~= 0) then
		if (km_debug) then print("Resolve Ground: Is In Ahn'Qiraj"); end
		return "/cast " .. GetMountName(km_qiraj[math.random(1, #km_qiraj)]);
	elseif IsInUndermine() and (#km_goblin > 0) and (km_goblin[1] ~= 0) then
		if (km_debug) then print("Resolve Ground: Is In Undermine"); end
		return "/cast " .. GetMountName(km_goblin[math.random(1, #km_goblin)]);
	else
		return nil;
	end
end

function ResolveMountType(mountType)
	if (mountType == "chauffer") then
		return "/cast " .. C_MountJournal.GetMountInfoByID(IsJointMount(678));

	elseif (mountType == "vendor") then
		if (#km_vendor == 0) then
			if (km_debug) then print("Resolve Vendor: Summon Favorite"); end
			return "/run C_MountJournal.SummonByID(0);";
		else
			if (km_debug) then print("Resolve Vendor: Summon Selected"); end
			if (km_vendor[math.random(1, #km_vendor)] == 0) then
				return "/run C_MountJournal.SummonByID(0);";
			else
				return "/cast " .. GetMountName(km_vendor[math.random(1, #km_vendor)]);
			end
		end

	elseif (mountType == "swimming") then
		if IsInVashjir() and (hasVashjir == 1) then
			if (km_debug) then print("Resolve Swimming: Is In Vashj'ir"); end
			--Vashj'ir Seahorse
			return "/cast " .. C_MountJournal.GetMountInfoByID(373);
		else
			--swimming
			if (#km_swim == 0) then
				if (km_debug) then print("Resolve Swimming: Summon Favorite"); end
				return "/run C_MountJournal.SummonByID(0);";
			else
				if (km_debug) then print("Resolve Swimming: Summon Selected"); end
				if (km_swim[math.random(1, #km_swim)] == 0) then
					return "/run C_MountJournal.SummonByID(0);";
				else
					return "/cast " .. GetMountName(km_swim[math.random(1, #km_swim)]);
				end
			end
		end

	elseif (mountType == "flying") then
		if (#km_flying == 0) then
			if (km_debug) then print("Resolve Flying: Summon Favorite"); end
			return "/run C_MountJournal.SummonByID(0);";
		else
			if (km_debug) then print("Resolve Flying: Summon Selected"); end
			if (km_flying[math.random(1, #km_flying)] == 0) then
				return "/run C_MountJournal.SummonByID(0);";
			else
				return "/cast " .. GetMountName(km_flying[math.random(1, #km_flying)]);
			end
		end

	elseif (mountType == "fparty") then
		if (#km_fparty == 0) then
			if (km_debug) then print("Resolve Flying - Party: Summon Favorite"); end
			return "/run C_MountJournal.SummonByID(0);";
		else
			if (km_debug) then print("Resolve Flying - Party: Summon Selected"); end
			if (km_fparty[math.random(1, #km_fparty)] == 0) then
				return "/run C_MountJournal.SummonByID(0);";
			else
				return "/cast " .. GetMountName(km_fparty[math.random(1, #km_fparty)]);
			end
		end

	elseif (mountType == "ground") then
		if (#km_ground == 0) then
			if (km_debug) then print("Resolve Ground: Summon Favorite"); end
			return "/run C_MountJournal.SummonByID(0);";
		else
			if (km_debug) then print("Resolve Ground: Summon Selected"); end
			if (km_ground[math.random(1, #km_ground)] == 0) then
				return "/run C_MountJournal.SummonByID(0);";
			else
				return "/cast " .. GetMountName(km_ground[math.random(1, #km_ground)]);
			end
		end

	elseif (mountType == "gparty") then
		if (#km_gparty == 0) then
			if (km_debug) then print("Resolve Ground - Party: Summon Favorite"); end
			return "/run C_MountJournal.SummonByID(0);";
		else
			if (km_debug) then print("Resolve Ground - Party: Summon Selected"); end
			if (km_gparty[math.random(1, #km_gparty)] == 0) then
				return "/run C_MountJournal.SummonByID(0);";
			else
				return "/cast " .. GetMountName(km_gparty[math.random(1, #km_gparty)]);
			end
		end

	end
end

function UseSwimming()
	return (GetTime() - lastDryTime >= 1);
end

function ToonCanFlyArea()
	return (ToonCanFly() and IsFlyableArea());
end

function ToonCanFly()
	return (UnitLevel("player") >= 30) or C_MountJournal.IsDragonridingUnlocked();
end

function KhesycMountExceptions()
	if (AuraUtil.FindAuraByName("Empowered Feather", "player", "HARMFUL") ~= nil) then
		if (km_debug) then print("Khes'yc Mount - Tindral Sageswift; Transition"); end
		return true;
	elseif (AuraUtil.FindAuraByName("Blessing of the Emerald Dream", "player", "HARMFUL") ~= nil) then
		if (km_debug) then print("Khes'yc Mount - Tindral Sageswift; End"); end
		return true;
	elseif (AuraUtil.FindAuraByName("Soaring Reshii", "player", "HARMFUL") ~= nil) then
		if (km_debug) then print("Khes'yc Mount - Dimensius; Transition"); end
		return true;
	elseif (UnitAffectingCombat("player") and (AuraUtil.FindAuraByName("Radiant Light", "player", "HARMFUL") ~= nil)) then
		if (km_debug) then print("Khes'yc Mount - Dawnbreaker; Rasha'nan"); end
		return true;
	else
		return false;
	end
end

function KhesycMountCreateMacro()
	local globalMacros, numMacros = GetNumMacros();
	numMacros = globalMacros + numMacros;
	local macroExists = false;
	if (globalMacros > 0) then
		for i = 1, globalMacros do
			local macroName = GetMacroInfo(i);
			if (macroName == "km_mount") then macroExists = true; end
		end
	end
	if (numMacros > 0) then
		for i = 121, 120 + numMacros do
			local macroName = GetMacroInfo(i);
			if (macroName == "km_mount") then macroExists = true; end
		end
	end

	if (not macroExists) then
		if (km_debug) then print("Macro not found: Create Macro"); end
		CreateMacro("km_mount", "inv_horse3saddle006_stormsong_black", macroTitle .. macroText);
	end
end

function KhesycMountUpdateMacro()
	if (km_debug) then print("Khes'yc Mount - Update Macro!"); end
	KhesycMountCreateMacro();
	macroText = "/km\n";

	if not IsFlying() then
		--special mounted commands
		local _, _, classId = UnitClass("player");
		if KhesycMountIsMounted() then
			if (km_debug) then print("Khes'yc Mount - player is mounted, run special commands!"); end
			if IsControlKeyDown() then
				macroText = macroText .. "/run EjectPassengerFromSeat(1);\n/run EjectPassengerFromSeat(2);";

			elseif IsShiftKeyDown() then
				macroText = macroText .. "/mountspecial";

			elseif IsAltKeyDown() then
				macroText = macroText .. ResetPlayerPitch();

			else
				macroText = macroText .. macroDruid .. "/dismount";

			end
		--summon mount commands
		else
			if (km_debug) then print("Khes'yc Mount - player NOT is mounted, run mount selection!"); end
			macroText = macroText .. macroDruid;
			if (UnitLevel("player") < 10) then
				--no riding skill, summon chauffered mount by faction
				macroText = macroText .. ResolveMountType("chauffer");

			elseif IsShiftKeyDown() then
				--vendor mount
				macroText = macroText .. ResolveMountType("vendor");

			elseif IsControlKeyDown() then
				--summon random favorite mount
				macroText = macroText .. "/run C_MountJournal.SummonByID(0);";

			elseif IsSubmerged() and UseSwimming() then
				macroText = macroText .. ResolveMountType("swimming");

			else
				if (KhesycMountExceptions()) then
					C_MountJournal.SummonByID(0);
				elseif (ResolveArea() ~= nil) then
					macroText = macroText .. ResolveArea();
				elseif ToonCanFlyArea() and not IsIndoors() then
					if (not UnitInRaid("player") and UnitInParty("player") and (GetNumGroupMembers() > 1)) then
						--flying party
						macroText = macroText .. ResolveMountType("fparty");
					else
						--flying
						macroText = macroText .. ResolveMountType("flying");
					end
				elseif not IsIndoors() then
					if (not UnitInRaid("player") and UnitInParty("player") and (GetNumGroupMembers() > 1)) then
						--ground party
						macroText = macroText .. ResolveMountType("gparty");
					else
						--ground
						macroText = macroText .. ResolveMountType("ground");
					end
				else
					--player is indoors, check for specific class abilities (Cat Form, Ghost Wolf, etc)
					local _, _, classId = UnitClass("player");
					local spellInfo = 0;
					if (classId == 7) then -- shaman (7) = Ghost Wolf
						spellInfo = C_Spell.GetSpellInfo(2645);
					elseif (classId == 11) then -- druid (11) = Cat Form
						spellInfo = C_Spell.GetSpellInfo(768);
					else
						spellInfo = nil;
					end
					if (spellInfo ~= nil) then macroText = macroText .. "/cast " .. spellInfo["name"]; end
				end
			end
		end
	elseif IsAltKeyDown() then
		if (km_debug) then print("Khes'yc Mount - player is mounted, run special commands!"); end
		macroText = macroText .. ResetPlayerPitch();
	else
		if (km_debug) then print("Khes'yc Mount - player is flying. abort."); end
	end
	EditMacro(GetMacroIndexByName("km_mount"), nil, "inv_horse3saddle006_stormsong_black", macroTitle .. macroText);
end

function IsDynamicEnabled()
	local isEnabled = true;
	AuraUtil.ForEachAura("player", "HELPFUL", nil, function(name, _, _, _, _, _, _, _, _, spellId, ...)
		if spellId == 404468 then
			isEnabled = false;
		end
	end)
	return isEnabled;
end

local pitchLock = 0;
function ResetPlayerPitch()
	--print("Attempting to reset pitch...");\
	--TODO: make the movement angle match the camera angle
	--NOTE: if I can force the movement angle to match the camera angle then
		--I can remove all the pitchLock variable references and the toggled
		--pitch lock state by just setting the pitchlock, matching the movement
		--angle, then restoring the pitchlock again.
		--Currently this tactic isn't allowed by Blizz.
	if (pitchLock == 0) then
		--this command changes the view angle, but not the movement angle
		print("Khes'yc Mount - Pitch Locked!");
		pitchLock = 1;
		if IsDynamicEnabled() and not IsSubmerged() then
			return "/console pitchlimit 6";
		else
			return "/console pitchlimit 0";
		end
	else
		--this restores the view angle to default
		print("Khes'yc Mount - Flying Free!");
		pitchLock = 0;
		return "/console pitchlimit 90";
	end
end

function KhesycMountSetTooltip(pos)
	local mountId = 0;

	if (effect == "add") then
		mountId = mountJournal[nameKey[km_list[pos + listInd - 1]]]["id"];
	else
		mountId = km_list[pos + listInd - 1];
	end

	if (mountId ~= nil) then
		local _, spellId = C_MountJournal.GetMountInfoByID(mountId);
		local displayId, description, source = C_MountJournal.GetMountInfoExtraByID(mountId);

		if (displayId ~= nil) then
			km_DisplayMounts.ModelPreview:Show();
			km_DisplayMounts.ModelPreview.Model:SetDisplayInfo(displayId);
			km_DisplayMounts.ModelPreview.Model:SetRotation(-MODELFRAME_DEFAULT_ROTATION);
		end

		if (spellId ~= nil) then
			GameTooltip:SetOwner(km_DisplayMounts.ModelPreview.Model, "ANCHOR_BOTTOM");
			GameTooltip:ClearLines();
			GameTooltip:SetMountBySpellID(spellId);
			GameTooltip:Show();
		end
	end
end

function KhesycMountResetTooltip()
	km_DisplayMounts.ModelPreview:Hide();
	GameTooltip:Hide();
end