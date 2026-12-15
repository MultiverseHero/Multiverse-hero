'use strict'

// Standalone deterministic prototype for GAME_DESIGN.md, draft 0.25.
// Run with node prototypes/staff-ailments.cjs.
// Fixture assumptions: Cold has sufficient buildup to Freeze, both spells are
// unlocked, Discharge is selected by the scenario, and mitigation is omitted.
const cycle = ['Cold', 'Basic', 'Lightning', 'Basic']
const settings = Object.freeze({
  baseDamage: 100,
  freezeTime: 2000,
  shockTime: 2000,
  shockMultiplier: 1.2,
  explosionDamage: 70,
  lightningBonus: 30,
  dischargeBonus: 50,
  explosionRadius: 4
})

function enemy(id, hp, position = 0) {
  return { id, hp, position, freezeUntil: 0, shockUntil: 0 }
}

function staff(passives = {}) {
  return { step: 0, lightningReady: false, passives, lastAttackAt: 0 }
}

function ailmentsAt(target, at) {
  return {
    frozen: target.freezeUntil > at,
    shocked: target.shockUntil > at
  }
}

function dealDamage(target, amount, source, events) {
  const oldHp = target.hp
  target.hp = Math.max(0, target.hp - amount)
  events.push({ type: 'hit', target: target.id, source, damage: amount })
  if (oldHp > 0 && target.hp === 0) {
    events.push({ type: 'kill', target: target.id, source })
    return true
  }
  return false
}

function attack(weapon, { at, targets, enemies = targets, discharge = false }) {
  if (!Number.isSafeInteger(at) || at < weapon.lastAttackAt) {
    throw new RangeError('Attack time must be a nondecreasing integer in milliseconds')
  }
  weapon.lastAttackAt = at
  const liveTargets = [...new Set(targets)].filter(target => target.hp > 0)
  if (liveTargets.length === 0) return []

  const action = cycle[weapon.step]
  weapon.step = (weapon.step + 1) % cycle.length
  const bonusTarget = weapon.lightningReady ? liveTargets[0] : null
  weapon.lightningReady = false
  const explosions = []
  const events = []

  for (const target of liveTargets) {
    const { frozen, shocked } = ailmentsAt(target, at)
    const consumesShock = discharge && shocked
    if (consumesShock) {
      target.shockUntil = 0
      events.push({ type: 'consume', ailment: 'Shock', target: target.id })
    }

    const damage = consumesShock
      ? settings.baseDamage + settings.dischargeBonus
      : Math.round(settings.baseDamage * (shocked ? settings.shockMultiplier : 1))
    const killed = dealDamage(target, damage, 'direct', events)

    if (killed) {
      if (frozen && weapon.passives.explosion) explosions.push(target)
      if (shocked && !consumesShock && weapon.passives.lightning) {
        weapon.lightningReady = true
      }
      continue
    }

    if (action === 'Cold') target.freezeUntil = at + settings.freezeTime
    if (action === 'Lightning') target.shockUntil = at + settings.shockTime
  }

  // Resolve secondary damage after direct hits. Secondary kills have no
  // access to the direct kill passives in this experiment.
  if (bonusTarget && bonusTarget.hp > 0) {
    const multiplier = ailmentsAt(bonusTarget, at).shocked ? settings.shockMultiplier : 1
    dealDamage(bonusTarget, Math.round(settings.lightningBonus * multiplier), 'lightning bonus', events)
  }
  for (const origin of explosions) {
    events.push({ type: 'explosion', target: origin.id })
    for (const target of new Set(enemies)) {
      if (target.hp <= 0 || Math.abs(origin.position - target.position) > settings.explosionRadius) continue
      const multiplier = ailmentsAt(target, at).shocked ? settings.shockMultiplier : 1
      dealDamage(target, Math.round(settings.explosionDamage * multiplier), 'explosion', events)
    }
  }
  return events
}

function check(actual, expected, label) {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    throw new Error(label + ': expected ' + JSON.stringify(expected) + ', got ' + JSON.stringify(actual))
  }
}

function run() {
  const traces = []
  const target = enemy('boss', 2000)
  const weapon = staff()
  for (const [at, damage, frozen, shocked] of [
    [0, 100, true, false],
    [500, 100, true, false],
    [1000, 100, true, true],
    [1500, 120, true, true]
  ]) {
    const events = attack(weapon, { at, targets: [target] })
    check(events[0].damage, damage, 'Shock affects later hits')
    check(ailmentsAt(target, at), { frozen, shocked }, 'Ailment overlap')
  }
  check(ailmentsAt(target, 2000), { frozen: false, shocked: true }, 'Exact expiry')
  traces.push('Ailment overlap, later-hit amplification, and exact expiry')

  for (const explosion of [false, true]) {
    for (const lightning of [false, true]) {
      const primary = enemy('A', 80)
      const nearby = enemy('B', 50, 2)
      primary.freezeUntil = primary.shockUntil = nearby.shockUntil = 2000
      const weapon = staff({ explosion, lightning })
      const events = attack(weapon, { at: 1500, targets: [primary], enemies: [primary, nearby] })
      check(events.filter(event => event.type === 'explosion').length, Number(explosion), 'Explosion passive')
      check(nearby.hp, explosion ? 0 : 50, 'Blast collateral')
      check(weapon.lightningReady, lightning, 'Direct kill passive')
      const next = enemy('C', 125)
      const resolved = attack(weapon, { at: 1600, targets: [next] })
      check(weapon.lightningReady, false, 'Charge consumed once')
      check(resolved.filter(event => event.source === 'lightning bonus' && event.type === 'hit').length, Number(lightning), 'Bonus on next hit')
    }
  }
  traces.push('Four passive combinations, secondary kills, and one-use charge')

  const expiring = enemy('expired Freeze', 80)
  expiring.freezeUntil = 2000
  expiring.shockUntil = 3000
  const passives = staff({ explosion: true, lightning: true })
  const events = attack(passives, { at: 2000, targets: [expiring] })
  check(events.some(event => event.type === 'explosion'), false, 'Expired Freeze')
  check(passives.lightningReady, true, 'Shock still qualifies')

  const weaponWithArea = staff()
  attack(weaponWithArea, { at: 0, targets: [] })
  check(weaponWithArea.step, 0, 'Miss retains cycle step')
  const crowd = [enemy('1', 500), enemy('2', 500)]
  attack(weaponWithArea, { at: 500, targets: crowd })
  check(weaponWithArea.step, 1, 'Two targets advance once')
  const unshocked = enemy('unshocked', 100)
  const lightningAttack = staff({ lightning: true })
  lightningAttack.step = 2
  attack(lightningAttack, { at: 0, targets: [unshocked] })
  check(lightningAttack.lightningReady, false, 'Lethal Lightning cannot self-qualify')

  const consumed = enemy('consumed', 150)
  consumed.shockUntil = 2000
  const consumingAttack = staff({ lightning: true })
  attack(consumingAttack, { at: 0, targets: [consumed], discharge: true })
  check([consumed.hp, consumingAttack.lightningReady], [0, false], 'Consumed Shock does not qualify for a kill passive')
  traces.push('Independent expiry, misses, area cadence, and lethal hit ordering')

  const totals = []
  for (const following of [0, 1, 2]) {
    const outcomes = []
    for (const discharge of [false, true]) {
      const boss = enemy('boss', 2000)
      boss.shockUntil = 2000
      const weapon = staff({ lightning: true })
      weapon.step = 3 // Keep the calibration hits free of Shock reapplication.
      const first = attack(weapon, { at: 0, targets: [boss], discharge })
      check(first.filter(event => event.type === 'consume').length, Number(discharge), 'Consumption once')
      for (let i = 1; i <= following; i++) attack(weapon, { at: i * 500, targets: [boss] })
      outcomes.push(2000 - boss.hp)
    }
    totals.push(outcomes)
  }
  check(totals, [[120, 150], [240, 250], [360, 350]], 'Retain versus consume')
  traces.push('Shock breakpoint: ' + JSON.stringify(totals))
  return traces
}

for (const result of run()) console.log('PASS ' + result)
