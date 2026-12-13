-- No real receipts or prompts. Never allow a client to grant an entitlement in production.
local studio = game:GetService("RunService"):IsStudio()
local vault = require(script.Parent.OfflineVaultManager)
local Marketplace = {}

function Marketplace.HasPass(data)
	return studio and data.MockExtraScan == true
end

function Marketplace.Mock(data, room, product, serial, slot, now)
	if not studio then return nil end
	if product == "Instant" then
		if not room and vault.Instant(data,slot,os.time()) then return "Взлом завершён" end
		return nil
	end
	if not room or room.Serial ~= serial or room.Scanned then return nil end
	if product == "Hint" and not room.Hint and not room.OfferUntil then
		room.Hint = if not room.Anomaly then "Чисто  •  SAFE EXIT"
			elseif room.Triggered then "Сущность преследует вас"
			else "Ищите здесь  •  "..room.Zone
		return room.Hint
	end
	if not room.OfferUntil or now > room.OfferUntil or room.Shots ~= 0 then return nil end
	if product == "Retry" and not room.UsedRetry then
		room.UsedRetry = true
	elseif product == "Extra" and not Marketplace.HasPass(data) then
		data.MockExtraScan = true
	else
		return nil
	end
	room.Shots, room.OfferUntil = 1, nil
	return if product == "Extra" then "Пропуск активирован" else "Дополнительный скан готов"
end

return Marketplace
