-- Společný základ animovaných postav: posbírá díly podle kloubů a každý snímek je rozmístí.
-- Pohyb kloubu je { CFrame, Scale }: bod modelu x skončí v CFrame * (Scale * x).
local Puppet = {}

local ONE = Vector3.new(1, 1, 1)
local HIDDEN = 0.02 -- menší měřítko už znamená neviditelný díl

function Puppet.Ease(t, from, to)
	t = math.clamp((t - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Otočení a zvětšení kolem bodu, případně s posunem.
function Puppet.About(pivot, rx, ry, rz, scale, shift)
	scale = type(scale) == "number" and ONE * scale or scale or ONE
	return { CFrame = CFrame.new(shift and pivot + shift or pivot) * CFrame.Angles(rx or 0, ry or 0, rz or 0) * CFrame.new(-pivot * scale), Scale = scale }
end

-- Drobnost postavená v počátku se přenese na dané místo.
function Puppet.Put(position, scale, rx, ry, rz)
	return { CFrame = CFrame.new(position) * CFrame.Angles(rx or 0, ry or 0, rz or 0), Scale = ONE * (scale or 1) }
end

-- Díly se kvůli streamování světa mohou objevit později, proto se hledají průběžně.
function Puppet.Collect(model, origin, parts)
	for _, item in ipairs(model:GetChildren()) do
		-- Neviditelné zábrany a místa pro nápovědu (bez kloubu) k postavě nepatří, zůstanou, jak jsou.
		local helper = item:IsA("BasePart") and item.Transparency >= 1 and not item:GetAttribute("Joint")
		if item:IsA("BasePart") and not helper and not parts[item] then
			parts[item] = {
				Joint = item:GetAttribute("Joint") or "Body",
				Offset = origin:ToObjectSpace(item.CFrame),
				Size = item.Size,
				Skin = item:GetAttribute("Skin"),
				Clear = item:GetAttribute("Clear") or 0,
				Scale = ONE,
			}
		end
	end
end

-- Spočítá polohu a velikost dílu v prostoru modelu. body je pohyb celého těla, nebo nil.
function Puppet.Pose(info, joint, body)
	local scale = joint and joint.Scale or ONE
	local position, rotation = info.Offset.Position, info.Offset.Rotation
	if joint then
		position = joint.CFrame * (position * scale)
		rotation = joint.CFrame.Rotation * rotation
	end
	if body then
		position = body.CFrame * (position * body.Scale)
		rotation = body.CFrame.Rotation * rotation
		scale *= body.Scale
	end
	return CFrame.new(position) * rotation, scale
end

-- options: Blink = zavřené oči, SkinColor a SkinHide pro kůži, Free = klouby, které se s tělem nehýbou.
function Puppet.Apply(parts, origin, joints, body, options)
	for item, info in pairs(parts) do
		if not item.Parent then
			parts[item] = nil
			continue
		end
		local joint = joints[info.Joint]
		local pose, scale = Puppet.Pose(info, joint, not (options.Free and options.Free[info.Joint]) and body or nil)
		local visible = scale.X > HIDDEN
		local clear = visible and info.Clear or 1
		if info.Skin then
			if options.SkinColor then
				item.Color = options.SkinColor
			end
			clear = math.max(clear, options.SkinHide or 0)
		end
		if item.Transparency ~= clear then
			item.Transparency = clear
		end
		if visible then
			if info.Joint == "Eyes" and options.Blink then
				scale *= Vector3.new(1, 0.12, 1)
			end
			if scale ~= info.Scale then
				info.Scale = scale
				-- Měřítko je po osách modelu, díl může být natočený jinak.
				local along = info.Offset.Rotation:VectorToObjectSpace(scale)
				item.Size = info.Size * Vector3.new(math.abs(along.X), math.abs(along.Y), math.abs(along.Z))
			end
			item.CFrame = origin * pose
		end
	end
end

return Puppet
