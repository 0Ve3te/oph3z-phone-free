local MAX_TX = 100

local function cidOf(src)
    return GetIdentifier(src)
end

local function listTx(citizenid)
    Sql.Wait()
    return Sql.Query(
        'SELECT `id`, `kind`, `amount`, `party`, `number`, `note`, `ts` FROM `oph3z_phone_transactions` ' ..
        'WHERE `citizenid` = ? ORDER BY `id` DESC LIMIT ?',
        { citizenid, MAX_TX }
    )
end

local function bankOf(src)
    return Bank.Get(cidOf(src))
end

local function comma(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    return (s:reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', ''))
end

local function logTx(citizenid, tx)
    tx.ts = tx.ts or os.time()

    Sql.Wait()
    tx.id = Sql.Insert(
        'INSERT INTO `oph3z_phone_transactions` (`citizenid`, `kind`, `amount`, `party`, `number`, `note`, `ts`) ' ..
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        { citizenid, tx.kind, math.floor(tonumber(tx.amount) or 0), tx.party, tx.number, tx.note, tx.ts }
    )
    if not tx.id then
        print(('^1[oph3z-phone] Wallet: failed to save transaction for %s.^0'):format(citizenid))
        return nil
    end

    Sql.Execute(
        'DELETE FROM `oph3z_phone_transactions` WHERE `citizenid` = ? AND `id` NOT IN ' ..
        '(SELECT `id` FROM (SELECT `id` FROM `oph3z_phone_transactions` WHERE `citizenid` = ? ORDER BY `id` DESC LIMIT ?) AS keep)',
        { citizenid, citizenid, MAX_TX }
    )
    return tx
end

-- Server-side API for trusted resources to add a completed bank transaction to Wallet history.
-- This records history only; it does not change the player's bank balance.
exports('LogTransaction', function(src, data)
    src = tonumber(src)
    if not src or src < 1 or type(data) ~= 'table' then return false end

    local citizenid = cidOf(src)
    local amount = tonumber(data.amount)
    local kind = tostring(data.kind or 'sent')
    local allowedKinds = { sent = true, received = true, bill = true }

    if not citizenid or not amount or amount <= 0 or not allowedKinds[kind] then
        return false
    end

    local tx = logTx(citizenid, {
        kind = kind,
        amount = math.floor(amount),
        party = tostring(data.party or 'Transakcja'):sub(1, 64),
        number = data.number and tostring(data.number):sub(1, 24) or nil,
        note = data.note and tostring(data.note):sub(1, 120) or nil,
        ts = tonumber(data.ts) or os.time(),
    })

    return tx ~= nil
end)

local function personalAccountNumber(cid)
    if type(cid) ~= 'string' or cid == '' then return nil end
    if GetResourceState('Renewed-Banking') ~= 'started' then
        print('^3[oph3z-phone] Wallet: Renewed-Banking is not started; transfer code unavailable.^0')
        return nil
    end

    local ok, row = pcall(function()
        Sql.Wait()
        return Sql.Single(
            'SELECT `account_number` FROM `bank_personal_account_numbers` WHERE `citizenid` = ? LIMIT 1',
            { cid }
        )
    end)

    if not ok then
        print(('^1[oph3z-phone] Wallet: failed to load personal account number: %s^0'):format(tostring(row)))
        return nil
    end
    if type(row) ~= 'table' then
        print(('^3[oph3z-phone] Wallet: no LS Bank account number found for citizenid %s.^0'):format(cid))
        return nil
    end

    local accountNumber = tostring(row.account_number or '')
    if not accountNumber:match('^%d%d%d%d%d$') then
        print(('^1[oph3z-phone] Wallet: invalid LS Bank account number for citizenid %s.^0'):format(cid))
        return nil
    end
    return accountNumber
end

RegisterCallback('oph3z-phone:server:wallet:get', function(src)
    local cid = cidOf(src)
    if not cid then return {} end
    return {
        balance      = bankOf(src),
        transactions = listTx(cid),
        bills        = (BillsProvider.Get and BillsProvider.Get(cid, src)) or {},
        serverId     = src,
        accountId    = cid,
        accountNumber = personalAccountNumber(cid),
    }
end)

RegisterCallback('oph3z-phone:server:wallet:send', function()
    -- Legacy phone-number / server-ID transfers are intentionally disabled.
    -- Transfers are handled by the client bridge through Renewed-Banking.
    return { ok = false, reason = 'legacy_disabled' }
end)

RegisterCallback('oph3z-phone:server:wallet:bills', function(src)
    local cid = cidOf(src)
    if not cid then return {} end
    return (BillsProvider.Get and BillsProvider.Get(cid, src)) or {}
end)

RegisterCallback('oph3z-phone:server:wallet:pay', function(src, billId)
    local cid = cidOf(src)
    if not cid then return { ok = false } end

    local res = BillsProvider.Pay and BillsProvider.Pay(cid, src, billId) or { ok = false, reason = 'gone' }
    if not res or not res.ok then return res or { ok = false } end

    local tx = logTx(cid, { kind = 'bill', amount = res.amount, party = res.issuer, note = res.label })
    return { ok = true, balance = bankOf(src), tx = tx, bills = (BillsProvider.Get and BillsProvider.Get(cid, src)) or {} }
end)
