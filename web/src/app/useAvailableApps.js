import { useMemo } from 'react';
import { useSelector } from 'react-redux';
import { APPS } from './registry';
import { useT } from '../i18n/useT';

export function useAvailableApps() {
    const layout = useSelector((s) => s.apps.layout);
    const external = useSelector((s) => s.apps.external);
    const t = useT();

    return useMemo(() => {
        const list = [];
        for (const e of layout) {
            if (e.enabled === false) continue;
            const def = APPS[e.id];
            const store = e.store === true;
            list.push({
                id: e.id,
                label: ({
                    settings: t('apps.settings'),
                    maps: t('apps.maps'),
                    clock: t('apps.clock'),
                    calculator: t('apps.calculator'),
                    marketplace: t('apps.marketplace'),
                })[e.id] || (e.id === 'wallet' ? t('wallet.title') : (e.label || (def && def.name) || e.id)),
                icon: def && def.icon,
                external: false,
                store,
                deletable: store,
                place: e.place || 'grid',
                developer: store ? 'Oph3Z' : undefined,
                description: e.description,
                headerImage: e.headerImage,
                swiperItems: e.swiperItems,
            });
        }
        for (const a of external) {
            list.push({
                id: a.id,
                label: a.label || a.id,
                icon: a.icon,
                external: true,
                deletable: a.deletable !== false,
                place: a.place || 'grid',
                url: a.url,
                developer: a.developer,
                description: a.description,
                headerImage: a.headerImage,
                swiperItems: a.swiperItems,
            });
        }
        const map = {};
        for (const a of list) map[a.id] = a;
        return { list, map };
    }, [layout, external, t]);
}