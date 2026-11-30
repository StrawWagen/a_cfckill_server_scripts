-- drop health and armor where a player gets killed by another player
-- ranged kill: a med vial and a suit battery
-- melee kill: a health kit and 2 suit batteries
-- struggling players drop no batteries
-- only drops what the killer is missing, a full health killer gets no health
-- drops despawn after a while, but not while someone is near them

if CLIENT then return end

local MELEE_RANGE = 150
local DESPAWN_DELAY = 90
local DESPAWN_BLOCK_RANGE = 500 -- a player this close keeps the item around another DESPAWN_DELAY
local DROP_SPREAD = 8
local DROP_SPEED = 100
local DROP_POP_UP = Vector( 0, 0, 150 )

-- inside PlayerDeath hooks, frags and deaths don't count this death yet
-- the gamemode adds them after hooks run
local function isStruggling( ply )
    return ply:Deaths() > ply:Frags() * 2
end

local function anyPlayerNear( pos, range )
    local rangeSqr = range ^ 2
    for _, ply in player.Iterator() do
        if ply:GetPos():DistToSqr( pos ) < rangeSqr then return true end
    end

    return false
end

local function despawnLater( item )
    timer.Simple( DESPAWN_DELAY, function()
        if not IsValid( item ) then return end

        if anyPlayerNear( item:GetPos(), DESPAWN_BLOCK_RANGE ) then
            despawnLater( item )

            return
        end

        item:Remove()
    end )
end

local function dropItem( class, pos )
    local item = ents.Create( class )
    item:SetPos( pos + VectorRand() * DROP_SPREAD )
    item:SetAngles( AngleRand() )
    item:Spawn()

    local scatter = VectorRand() * DROP_SPEED
    item:GetPhysicsObject():SetVelocity( scatter + DROP_POP_UP )

    despawnLater( item )
end

hook.Add( "PlayerDeath", "CFC_KillArmorHealth_DropLoot", function( victim, _, attacker )
    if not IsValid( attacker ) or not attacker:IsPlayer() then return end
    if attacker == victim then return end

    local pos = victim:WorldSpaceCenter()
    local dropsHealth = attacker:Health() < attacker:GetMaxHealth()
    local dropsArmor = attacker:Armor() < attacker:GetMaxArmor() and not isStruggling( victim )
    local isMelee = pos:DistToSqr( attacker:WorldSpaceCenter() ) < MELEE_RANGE ^ 2

    if isMelee then
        if dropsHealth then
            dropItem( "item_healthkit", pos )
        end
        if dropsArmor then
            dropItem( "item_battery", pos )
            dropItem( "item_battery", pos )
        end
    else
        if dropsHealth then
            dropItem( "item_healthvial", pos )
        end
        if dropsArmor then
            dropItem( "item_battery", pos )
        end
    end
end )
