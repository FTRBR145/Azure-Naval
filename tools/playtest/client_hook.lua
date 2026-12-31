	do -- TESTHOOK
		local p = player
		local y = p:GetAttribute("TYaw") if y then Controls.Yaw = y p:SetAttribute("TYaw", nil) end
		if p:GetAttribute("TFace") and own then
			local best, bd = nil, 1e9
			for _, s in ShipView.Ships do if s.Team ~= own.Team and s.Visible and s.Health > 0 then local d = (s.Position - own.Position).Magnitude if d < bd then best, bd = s, d end end end
			if best then local o = best.Position - own.Position Controls.Yaw = math.atan2(-o.X, -o.Z) + (p:GetAttribute("TOff") or 0) Controls.Pitch = math.rad(4) p:SetAttribute("TFace", nil) end
		end
		local z = p:GetAttribute("TZoom") if z ~= nil then Controls.SetAiming(z) p:SetAttribute("TZoom", nil) end
		Controls.FireHeld = p:GetAttribute("TFire") == true
		local w = p:GetAttribute("TWeapon") if w then Controls.OnWeapon(w) p:SetAttribute("TWeapon", nil) end
		local m = p:GetAttribute("TMove") if m then move = m end
		local t = Controls.Target
		p:SetAttribute("TInfo", string.format("target %s lock %.2f zoom %.1f yaw %.3f offs %.3f vis %d err %.2f", t and own and t.Class .. math.floor((t.Position - own.Position).Magnitude) or "-", ShipView.LockProgress, Controls.Zoom, Controls.Yaw, t and workspace.CurrentCamera.CFrame.LookVector:Angle(t.Position + Vector3.yAxis * 3 - workspace.CurrentCamera.CFrame.Position) or -1, (function() local n = 0 for _, s in ShipView.Ships do if own and s.Team ~= own.Team and s.Visible then n += 1 end end return n end)(), ShipView.Error))
	end
