import 'package:flutter/material.dart';

import '../app/game_controller.dart';
import '../content/codex.dart';
import '../core/engine.dart';
import '../core/model.dart';
import '../core/rules.dart';
import '../services/audio_service.dart';
import 'theme.dart';
import 'widgets.dart';

void showResult(BuildContext context, ActionResult r) {
  final ok = r.ok;
  final text = ok ? (r.text ?? 'Done.') : r.error!;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    width: 460,
    backgroundColor: C.panelHi,
    duration: const Duration(seconds: 3),
    content: Row(children: [
      Icon(ok ? Icons.check_circle_outline : Icons.error_outline, color: ok ? C.green : C.red, size: 18),
      const SizedBox(width: Space.s),
      Expanded(child: Text(text, style: T.bodyS.copyWith(color: C.text))),
    ]),
  ));
}

class ShipPanel extends StatefulWidget {
  final int initialTab;
  const ShipPanel({super.key, this.initialTab = 0});

  @override
  State<ShipPanel> createState() => _ShipPanelState();
}

class _ShipPanelState extends State<ShipPanel> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    return ModalFrame(
      title: 'ACV Meridian',
      subtitle: 'Courier, refitted · Commander ${ctl.gs.commanderName}',
      icon: Icons.rocket_launch_outlined,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TabStrip(tabs: const ['Ship', 'Cargo', 'Commander'], index: _tab, onChanged: (i) => setState(() => _tab = i)),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xl),
            child: switch (_tab) {
              0 => _ShipTab(ctl),
              1 => _CargoTab(ctl),
              _ => _CommanderTab(ctl),
            },
          ),
        ),
      ]),
    );
  }
}

class _ShipTab extends StatelessWidget {
  final GameController ctl;
  const _ShipTab(this.ctl);

  @override
  Widget build(BuildContext context) {
    final gs = ctl.gs;
    final e = ctl.engine;
    final left = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionLabel('Status'),
      Meter('Hull', gs.res(Resource.hull), tooltip: 'At 0 the ship is lost.'),
      const SizedBox(height: Space.s),
      Meter('Fuel', gs.res(Resource.fuel)),
      const SizedBox(height: Space.s),
      Meter('Life Support', gs.res(Resource.oxygen), tooltip: 'At 0 for three jumps the crew dies.'),
      const SizedBox(height: Space.s),
      Meter('Rations', gs.res(Resource.rations), tooltip: 'At 0 morale and trust fall every jump.'),
      const SizedBox(height: Space.s),
      Meter('Munitions', gs.res(Resource.ammo)),
      const SizedBox(height: Space.s),
      Meter('Med Supplies', gs.res(Resource.medicine)),
      const SizedBox(height: Space.m),
      KV('Credits', '₢${gs.res(Resource.credits)}', color: C.amber),
      KV('Salvage', '${gs.res(Resource.salvage)}'),
      const SizedBox(height: Space.l),
      const SectionLabel('Cost per jump'),
      KV('Fuel', '−${e.jumpCost}'),
      KV('Life support', gs.damaged.contains(ShipSystem.lifeSupport) ? '−8' : '−4'),
      KV('Rations', '−${gs.aliveCrew.length}  (one per crew member)'),
      KV('Time', '+1 day'),
    ]);
    final right = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionLabel('Ship systems'),
      for (final s in ShipSystem.values)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Row(children: [
            Icon(gs.damaged.contains(s) ? Icons.error_outline : Icons.check_circle_outline,
                size: 18, color: gs.damaged.contains(s) ? C.red : C.green),
            const SizedBox(width: Space.s),
            Expanded(child: Text(s.label, style: T.bodyM)),
            Text(gs.damaged.contains(s) ? s.damagedEffect : 'Online', style: T.bodyS.copyWith(color: gs.damaged.contains(s) ? C.red : C.textDim)),
          ]),
        ),
      const SizedBox(height: Space.s),
      Wrap(spacing: Space.s, runSpacing: Space.s, children: [
        Btn(
          'Field repair · ${e.fieldRepairCost} salvage',
          icon: Icons.handyman_outlined,
          dense: true,
          tooltip: e.fieldRepairBlock ??
              'Repairs one offline system (or +12 hull). Takes a day. Cheaper with an engineer on duty.',
          onPressed: e.fieldRepairBlock == null ? () => showResult(context, ctl.act((e) => e.fieldRepair())) : null,
        ),
        if (e.needsBeacon)
          Btn(
            'Emergency beacon',
            icon: Icons.sos_outlined,
            dense: true,
            kind: BtnKind.danger,
            tooltip: 'Call an Accord tender: +15 fuel, +10 rations, +10 life support. Costs 2 days and Accord standing.',
            onPressed: () => showResult(context, ctl.act((e) => e.emergencyBeacon(), ok: Sfx.alert)),
          ),
      ]),
      const SizedBox(height: Space.xl),
      SectionLabel('Upgrades', trailing: Text(e.hasShipyard ? 'Shipyard available' : 'Install at a shipyard', style: T.bodyS.copyWith(fontSize: 12))),
      for (final u in Upgrade.values) UpgradeRow(u),
    ]);
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth > 640
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: left),
              const SizedBox(width: Space.xxl),
              Expanded(child: right),
            ])
          : Column(children: [left, const SizedBox(height: Space.xl), right]),
    );
  }
}

class UpgradeRow extends StatelessWidget {
  final Upgrade u;
  const UpgradeRow(this.u, {super.key});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final lvl = ctl.gs.upgrade(u);
    final maxed = lvl >= GameEngine.maxUpgradeLevel;
    final cost = e.price(UpgradeInfo.cost(lvl));
    final can = e.hasShipyard && !maxed && ctl.gs.res(Resource.credits) >= cost;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.m),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(u.label, style: T.bodyM.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(width: Space.s),
              for (var i = 0; i < GameEngine.maxUpgradeLevel; i++)
                Container(
                  width: 14,
                  height: 5,
                  margin: const EdgeInsets.only(right: 3),
                  color: i < lvl ? C.cyan : C.border,
                ),
            ]),
            Text(u.effect, style: T.bodyS),
          ]),
        ),
        const SizedBox(width: Space.m),
        if (maxed)
          const TagChip('Max', color: C.green)
        else
          Btn(
            'Mk.${lvl + 1} · ₢$cost',
            dense: true,
            tooltip: !e.hasShipyard
                ? 'Only available at a shipyard.'
                : (ctl.gs.res(Resource.credits) < cost ? 'Not enough credits.' : 'Install now.'),
            onPressed: can ? () => showResult(context, ctl.act((e) => e.buyUpgrade(u), ok: Sfx.upgrade)) : null,
          ),
      ]),
    );
  }
}

class _CargoTab extends StatelessWidget {
  final GameController ctl;
  const _CargoTab(this.ctl);

  @override
  Widget build(BuildContext context) {
    final items = ctl.gs.items.entries.where((e) => e.value > 0).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionLabel('Inventory', trailing: Text('${items.length} item types', style: T.bodyS.copyWith(fontSize: 12))),
      if (items.isEmpty) Text('The hold is empty.', style: T.bodyS),
      for (final entry in items)
        if (kItems[entry.key] != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: Panel(
              accent: switch (kItems[entry.key]!.kind) {
                ItemKind.mission => C.amber,
                ItemKind.artifact => C.violet,
                ItemKind.key => C.cyan,
                _ => C.textDim,
              },
              child: _ItemTile(id: entry.key, qty: entry.value),
            ),
          ),
    ]);
  }
}

class _ItemTile extends StatelessWidget {
  final String id;
  final int qty;
  const _ItemTile({required this.id, required this.qty});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final it = kItems[id]!;
    final block = ctl.engine.itemBlock(id);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(it.name, style: T.h3.copyWith(fontSize: 16)),
            if (qty > 1) Text('  ×$qty', style: T.numM),
            const SizedBox(width: Space.s),
            TagChip(it.kind.label),
            const SizedBox(width: 6),
            if (it.rarity != 'Standard') TagChip(it.rarity, color: C.violet),
          ]),
          const SizedBox(height: 4),
          Text(it.description, style: T.bodyS),
          const SizedBox(height: 4),
          Text(it.use, style: T.bodyS.copyWith(color: C.text)),
        ]),
      ),
      if (it.usable) ...[
        const SizedBox(width: Space.m),
        Btn(
          it.useLabel ?? 'Use',
          kind: BtnKind.primary,
          dense: true,
          tooltip: block,
          onPressed: block == null ? () => showResult(context, ctl.act((e) => e.useItem(id))) : null,
        ),
      ],
    ]);
  }
}

class _CommanderTab extends StatelessWidget {
  final GameController ctl;
  const _CommanderTab(this.ctl);

  @override
  Widget build(BuildContext context) {
    final gs = ctl.gs;
    final next = gs.xpForNextRank;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${gs.rankTitle} ${gs.commanderName}', style: T.h2),
      Text('${gs.background.label} · ${gs.departure.label} (${gs.departure.difficulty})', style: T.bodyS),
      const SizedBox(height: Space.m),
      Meter(gs.rank >= 5 ? 'Experience (max rank)' : 'Experience to next rank', gs.xp, max: next, color: C.cyan, suffix: ' / $next'),
      const SizedBox(height: Space.xs),
      Text('Each rank adds +2% to every skill check.', style: T.bodyS.copyWith(fontSize: 12)),
      const SizedBox(height: Space.xl),
      LayoutBuilder(builder: (context, box) {
        final stats = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionLabel('Command record'),
          for (final s in Stat.values) ...[
            s == Stat.reputation
                ? Meter(s.label, gs.stat(s) + 100, max: 200, color: gs.stat(s) >= 0 ? C.amber : C.red, tooltip: 'From −100 to +100. Currently ${gs.stat(s)}.')
                : Meter(s.label, gs.stat(s), invert: s == Stat.tension, color: s == Stat.tension ? null : C.cyan),
            const SizedBox(height: Space.s),
          ],
        ]);
        final know = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionLabel('Xenological knowledge'),
          for (final sp in Species.values) ...[
            Meter(sp.label, gs.knowledge[sp] ?? 0, color: C.violet),
            const SizedBox(height: Space.s),
          ],
          const SizedBox(height: Space.s),
          Text('Knowledge unlocks options when dealing with each species.', style: T.bodyS.copyWith(fontSize: 12)),
          const SizedBox(height: Space.l),
          const SectionLabel('The core'),
          Text(
            '${gs.counter('core')} fragment${gs.counter('core') == 1 ? '' : 's'} decoded. '
            '${gs.counter('core') >= 3 ? 'Enough to broadcast its message.' : 'Three are needed to understand its message.'}',
            style: T.bodyM,
          ),
        ]);
        return box.maxWidth > 640
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: stats),
                const SizedBox(width: Space.xxl),
                Expanded(child: know),
              ])
            : Column(children: [stats, const SizedBox(height: Space.xl), know]);
      }),
    ]);
  }
}

// ─── Trade post & shipyard ───────────────────────────────────────────────────

class TradePanel extends StatelessWidget {
  const TradePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final ctl = GameScope.of(context);
    final e = ctl.engine;
    final gs = ctl.gs;
    final here = e.here;
    String note = '';
    if (gs.location == 'relay' && gs.flags.contains('pol_friend')) note = 'Quartermaster Pol gives you 20% off.';
    if (gs.location == 'wreckfield' && gs.flags.contains('moxen_hostile')) note = 'Moxen charges you 50% more.';
    return ModalFrame(
      title: '${here.name} Market',
      subtitle: here.npc == null ? null : '${here.npc}, ${here.npcRole ?? 'trader'}',
      icon: Icons.storefront_outlined,
      maxWidth: 820,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: Space.m),
          child: Text('₢${gs.res(Resource.credits)}', style: T.h2.copyWith(color: C.amber)),
        ),
      ],
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (note.isNotEmpty) ...[Text(note, style: T.bodyS.copyWith(color: C.amber)), const SizedBox(height: Space.m)],
          if (e.canTrade) ...[
            const SectionLabel('Supplies'),
            for (final w in kWares)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(w.name, style: T.bodyM.copyWith(fontWeight: FontWeight.w600)),
                      Text(w.detail, style: T.bodyS),
                    ]),
                  ),
                  if (kItems[w.id] != null && gs.itemCount(w.id) > 0)
                    Padding(padding: const EdgeInsets.only(right: Space.m), child: Text('Owned: ${gs.itemCount(w.id)}', style: T.bodyS)),
                  Btn(
                    '₢${e.price(w.price)}',
                    dense: true,
                    icon: Icons.add_shopping_cart,
                    tooltip: gs.res(Resource.credits) < e.price(w.price) ? 'Not enough credits.' : 'Buy',
                    onPressed: gs.res(Resource.credits) >= e.price(w.price) ? () => showResult(context, ctl.act((e) => e.buy(w.id))) : null,
                  ),
                ]),
              ),
            const SizedBox(height: Space.m),
            Row(children: [
              Expanded(
                child: Text('Salvage: ${gs.res(Resource.salvage)} units at ₢${e.salvageRate} each', style: T.bodyM),
              ),
              Btn(
                'Sell all salvage',
                dense: true,
                onPressed: gs.res(Resource.salvage) > 0 ? () => showResult(context, ctl.act((e) => e.sellSalvage())) : null,
              ),
            ]),
          ],
          if (e.hasShipyard) ...[
            const SizedBox(height: Space.xl),
            const SectionLabel('Shipyard'),
            Row(children: [
              Expanded(
                child: Text(
                  gs.damaged.isEmpty && gs.res(Resource.hull) >= 100
                      ? 'The Meridian needs no repairs.'
                      : 'Full repair: hull ${gs.res(Resource.hull)}→100${gs.damaged.isEmpty ? '' : ', ${gs.damaged.length} system(s)'} for ₢${e.repairCost}. Partial repairs if you cannot afford it all.',
                  style: T.bodyM,
                ),
              ),
              Btn(
                'Repair',
                dense: true,
                icon: Icons.build_outlined,
                onPressed: gs.damaged.isNotEmpty || gs.res(Resource.hull) < 100 ? () => showResult(context, ctl.act((e) => e.repairShip())) : null,
              ),
            ]),
            const SizedBox(height: Space.l),
            for (final u in Upgrade.values) UpgradeRow(u),
          ],
        ]),
      ),
    );
  }
}
