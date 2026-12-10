import { useEffect, useState } from 'react';
import { useDispatch, useSelector } from 'react-redux';
import { useT } from '../../i18n/useT';
import { lookupAccountNumber, sendMoney } from '../../store/slices/walletSlice';
import { pushToast } from '../../store/slices/toastSlice';
import { fmtMoney, digitsOf, initialOf } from './walletUtil';
import { ChevronLeft, SearchIcon } from './icons';

export default function SendMoney({ onClose, onSent }) {
    const dispatch = useDispatch();
    const t = useT('pl');
    const balance = useSelector((s) => s.wallet.balance);
    const myAccountNumber = useSelector((s) => s.wallet.accountNumber);

    const [amount, setAmount] = useState('');
    const [note, setNote] = useState('');
    const [query, setQuery] = useState('');
    const [recipient, setRecipient] = useState(null);
    const [lookingUp, setLookingUp] = useState(false);
    const [lookupError, setLookupError] = useState('');
    const [sending, setSending] = useState(false);

    const rawDigits = digitsOf(query).slice(0, 5);
    const amt = Math.floor(Number(amount) || 0);
    const canSend =
        !!recipient &&
        /^\d{5}$/.test(recipient.accountNumber || '') &&
        recipient.accountNumber !== myAccountNumber &&
        amt > 0 &&
        amt <= balance &&
        !sending;

    useEffect(() => {
        let cancelled = false;
        setRecipient(null);
        setLookupError('');

        if (rawDigits.length !== 5) {
            setLookingUp(false);
            return undefined;
        }

        setLookingUp(true);
        const timer = setTimeout(async () => {
            const result = await dispatch(lookupAccountNumber(rawDigits));
            if (cancelled) return;

            setLookingUp(false);
            if (result && result.success && result.accountNumber === rawDigits) {
                if (rawDigits === myAccountNumber) {
                    setLookupError('self');
                } else {
                    setRecipient({
                        accountNumber: result.accountNumber,
                        name: result.name || t('wallet.accountHolder')
                    });
                }
            } else {
                setLookupError('notfound');
            }
        }, 300);

        return () => {
            cancelled = true;
            clearTimeout(timer);
        };
    }, [rawDigits, myAccountNumber, dispatch, t]);

    const submit = async () => {
        if (!canSend) return;
        setSending(true);
        const res = await dispatch(sendMoney({
            amount: amt,
            note: note.trim(),
            accountNumber: recipient.accountNumber,
            recipientName: recipient.name
        }));
        setSending(false);

        if (res && res.ok) {
            dispatch(pushToast({
                app: 'wallet',
                title: t('wallet.sentToast', { amount: fmtMoney(amt) }),
            }));
            onSent();
        } else {
            const reason =
                res && ['funds', 'insufficient_funds'].includes(res.reason)
                    ? t('wallet.insufficient')
                    : res && ['notfound', 'recipient_not_found'].includes(res.reason)
                      ? t('wallet.noSuchNumber')
                      : res && res.reason === 'self_transfer'
                        ? t('wallet.cantSelf')
                        : res && res.reason === 'access'
                          ? t('wallet.transferAccessDenied')
                          : res && ['bank_unavailable', 'callback_unavailable', 'callback_error'].includes(res.reason)
                            ? t('wallet.bankUnavailable')
                            : res && res.reason === 'recipient_credit_failed'
                              ? t('wallet.recipientCreditFailed')
                              : t('wallet.sendFailed');
            dispatch(pushToast({ app: 'wallet', type: 'error', title: reason }));
        }
    };

    return (
        <div className="walletapp">
            <div className="wl-bar">
                <button className="wl-bar__back" onClick={onClose}>
                    <ChevronLeft />
                    <span>{t('common.cancel')}</span>
                </button>
                <span className="wl-bar__title">{t('wallet.send')}</span>
                <span className="wl-bar__spacer" />
            </div>

            <div className="wl-scroll">
                <div className="wl-amount">
                    <span className="wl-amount__cur">$</span>
                    <input
                        className="wl-amount__in"
                        inputMode="numeric"
                        value={amount}
                        placeholder="0"
                        onChange={(e) =>
                            setAmount(e.target.value.replace(/[^\d]/g, '').slice(0, 9))
                        }
                        autoFocus
                    />
                </div>
                <div className={amt > balance ? 'wl-avail is-over' : 'wl-avail'}>
                    {t('wallet.available')} {fmtMoney(balance)}
                </div>

                <div className="wl-section">{t('wallet.to')}</div>
                {recipient ? (
                    <div className="wl-chip">
                        <span className="wl-chip__av">{initialOf(recipient.name)}</span>
                        <div className="wl-chip__txt">
                            <span className="wl-chip__name">{recipient.name}</span>
                            <span className="wl-chip__num">{t('wallet.accountNumber')}: {recipient.accountNumber}</span>
                        </div>
                        <button
                            className="wl-chip__x"
                            onClick={() => {
                                setRecipient(null);
                                setQuery('');
                            }}
                            aria-label={t('common.delete')}
                        >
                            ✕
                        </button>
                    </div>
                ) : (
                    <>
                        <div className="wl-torow">
                            <div className="wl-search">
                                <SearchIcon />
                                <input
                                    value={query}
                                    inputMode="numeric"
                                    maxLength={5}
                                    placeholder={t('wallet.accountNumberPlaceholder')}
                                    onChange={(e) => setQuery(e.target.value.replace(/[^\d]/g, '').slice(0, 5))}
                                />
                            </div>
                        </div>

                        {lookingUp && (
                            <div className="wl-empty">{t('wallet.lookupLoading')}</div>
                        )}
                        {!lookingUp && lookupError === 'notfound' && (
                            <div className="wl-empty">{t('wallet.lookupNotFound')}</div>
                        )}
                        {!lookingUp && lookupError === 'self' && (
                            <div className="wl-empty">{t('wallet.cantSelf')}</div>
                        )}
                        {!lookingUp && rawDigits.length > 0 && rawDigits.length < 5 && (
                            <div className="wl-empty">{t('wallet.accountCodeHint')}</div>
                        )}
                    </>
                )}

                <div className="wl-section">{t('wallet.noteOptional')}</div>
                <input
                    className="wl-note"
                    value={note}
                    maxLength={80}
                    placeholder={t('wallet.notePlaceholder')}
                    onChange={(e) => setNote(e.target.value)}
                />
            </div>

            <div className="wl-foot">
                <button
                    className={canSend ? 'wl-send' : 'wl-send is-off'}
                    onClick={submit}
                    disabled={!canSend}
                >
                    {sending
                        ? t('wallet.sending')
                        : amt > 0
                          ? t('wallet.sendAmount', { amount: fmtMoney(amt) })
                          : t('wallet.send')}
                </button>
            </div>
        </div>
    );
}
