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
    Sql.Execute(
        'DELETE FROM `oph3z_phone_transactions` WHERE `citizenid` = ? AND `id` NOT IN ' ..
        '(SELECT `id` FROM (SELECT `id` FROM `oph3z_phone_transactions` WHERE `citizenid` = ? ORDER BY `id` DESC LIMIT ?) AS keep)',
        { citizenid, citizenid, MAX_TX }
    )
    return tx
end

local function personalAccountNumber(cid)
    if type(cid) ~= 'string' or cid == '' then return nil end

    local ok, row = pcall(function()
        Sql.Wait()
        return Sql.Single(
            'SELECT `account_number` FROM `bank_personal_account_numbers` WHERE `citizenid` = ? LIMIT 1',
            { cid }
        )
    end)
    if not ok or type(row) ~= 'table' then return nil end

    local accountNumber = tostring(row.account_number or '')
    if not accountNumber:match('^%d%d%d%d%d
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
    -- The Wallet client now submits five-digit account transfers through Renewed-Banking.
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
end)) then return nil end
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
    -- The Wallet client now submits five-digit account transfers through Renewed-Banking.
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