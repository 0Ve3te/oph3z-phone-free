local function callBankCallback(name, data)
    if GetResourceState('Renewed-Banking') ~= 'started' then
        return { success = false, reason = 'bank_unavailable' }
    end
    if type(lib) ~= 'table' or type(lib.callback) ~= 'table' or type(lib.callback.await) ~= 'function' then
        return { success = false, reason = 'callback_unavailable' }
    end

    local ok, result = pcall(function()
        return lib.callback.await(name, false, data)
    end)
    if not ok then
        print(('[oph3z-phone] Wallet bank callback failed (%s): %s'):format(name, tostring(result)))
        return { success = false, reason = 'callback_error' }
    end
    return result
end

RegisterNUICallback('phone:wallet:get', function(_, cb)
    cb(TriggerCallback('oph3z-phone:server:wallet:get') or {})
end)

RegisterNUICallback('phone:wallet:lookup', function(data, cb)
    local accountNumber = type(data) == 'table' and tostring(data.accountNumber or '') or ''
    if not accountNumber:match('^%d%d%d%d%d$') then
        cb({ success = false })
        return
    end

    local result = callBankCallback('Renewed-Banking:server:lookupAccountNumber', {
        accountNumber = accountNumber
    })
    cb(type(result) == 'table' and result or { success = false })
end)

RegisterNUICallback('phone:wallet:send', function(data, cb)
    if type(data) ~= 'table' then
        cb({ ok = false, reason = 'bad' })
        return
    end

    local accountNumber = tostring(data.accountNumber or '')
    local amount = tonumber(data.amount)
    if not accountNumber:match('^%d%d%d%d%d$') or not amount or amount < 1 or amount % 1 ~= 0 then
        cb({ ok = false, reason = 'bad' })
        return
    end

    -- The source account comes from the authenticated server-side Wallet profile,
    -- never from a value supplied by the NUI.
    local wallet = TriggerCallback('oph3z-phone:server:wallet:get') or {}
    local fromAccount = wallet.accountId
    if type(fromAccount) ~= 'string' or fromAccount == '' then
        cb({ ok = false, reason = 'account' })
        return
    end

    local result = callBankCallback('Renewed-Banking:server:transfer', {
        fromAccount = fromAccount,
        accountNumber = accountNumber,
        amount = math.floor(amount),
        comment = tostring(data.note or ''):sub(1, 80)
    })

    -- Renewed-Banking returns a bank-data table on success, but some compatible
    -- versions return boolean true. Both are successful responses.
    local rejected = result == nil or result == false
        or (type(result) == 'table' and (result.success == false or result.ok == false))
    if rejected then
        local reason = type(result) == 'table' and result.reason or 'bank_rejected'
        print(('[oph3z-phone] Wallet transfer rejected by Renewed-Banking: %s'):format(tostring(reason)))
        cb({ ok = false, reason = reason })
        return
    end

    -- Renewed-Banking records the Wallet history row itself. Re-read it instead
    -- of inserting a duplicate transaction from the phone resource.
    local updated = TriggerCallback('oph3z-phone:server:wallet:get') or {}
    cb({
        ok = true,
        balance = updated.balance,
        tx = updated.transactions and updated.transactions[1] or nil,
        accountNumber = updated.accountNumber
    })
end)

RegisterNUICallback('phone:wallet:bills', function(_, cb)
    cb(TriggerCallback('oph3z-phone:server:wallet:bills') or {})
end)

RegisterNUICallback('phone:wallet:pay', function(data, cb)
    cb(TriggerCallback('oph3z-phone:server:wallet:pay', data and data.id) or { ok = false })
end)

RegisterNetEvent('oph3z-phone:client:wallet:incoming', function(payload)
    SendNUIMessage({ action = 'phone:wallet:incoming', data = payload })
end)

RegisterNetEvent('oph3z-phone:client:wallet:bill', function(bill)
    SendNUIMessage({ action = 'phone:wallet:bill', data = bill })
end)