(() => {
  'use strict';

  const byId = id => document.getElementById(id);
  const root = document.documentElement;
  const games = byId('games');
  const search = byId('search');
  const saved = byId('saved');
  const back = byId('back');
  const toggle = byId('toggleAll');
  const empty = byId('empty');
  const guide = document.querySelector('.tutorial');
  const aliases = {
    league_of_legends: 'lol', counter_strike: 'cs cs2 csgo', mobile_legends: 'mlbb',
    rainbow_six_siege: 'r6 r6s', king_of_glory: 'kog hok', overwatch_2: 'ow2',
    call_of_duty_mw: 'cod', rocket_league: 'rl', starcraft_2: 'sc2',
    starcraft_brood_war: 'bw', league_of_legends_wildrift: 'wild rift wr'
  };
  const normalize = text => text.toLowerCase().normalize('NFD').replace(/\p{M}/gu, '')
    .replace(/[^\p{L}\p{N}]+/gu, ' ').trim();

  // Cache text once. The filter never measures or animates individual rows.
  const groups = Array.from(games.querySelectorAll('.game'), section => {
    const slug = section.dataset.game;
    const name = section.querySelector('.game-name').textContent;
    const rows = Array.from(section.querySelectorAll('.team-card'), link => ({
      node: link.parentElement, url: link.href, name: normalize(link.textContent)
    }));
    return { section, slug, name, rows, label: section.querySelector('.game-count'),
      gameWords: normalize(name).split(' '), codes: (aliases[slug] || '').split(' ') };
  });

  // SVG <use> instances have a shadow tree. Animate a temporary local copy
  // so that a card can play independently, even when its scene is shared.
  function playScene(summary) {
    if (!root.classList.contains('motion')) return;
    const svg = summary.querySelector('.scene');
    const still = svg?.firstElementChild;
    if (!still || still.localName !== 'use') return;
    const source = byId(still.getAttribute('href').slice(1));
    if (!source) return;

    const take = source.cloneNode(true);
    take.removeAttribute('id');
    const first = take.querySelector('.cue');
    if (!first) return;
    const finish = () => take.replaceWith(still);
    first.addEventListener('animationend', finish, { once: true });
    first.addEventListener('animationcancel', finish, { once: true });
    still.replaceWith(take);
  }

  for (const { section } of groups) {
    const summary = section.querySelector('summary');
    summary.addEventListener('pointerenter', event => {
      if (event.pointerType !== 'touch') playScene(summary);
    });
    summary.addEventListener('focus', () => {
      if (summary.matches(':focus-visible')) playScene(summary);
    });
    // A tap plays the same sequence while the team list opens, with no extra tap.
    summary.addEventListener('click', () => playScene(summary));
  }

  const storageKey = 'esport-ics:saved';
  let favorites = new Set();
  try {
    const urls = JSON.parse(localStorage.getItem(storageKey) || '[]');
    const available = new Set(groups.flatMap(group => group.rows.map(row => row.url)));
    if (Array.isArray(urls)) favorites = new Set(urls.filter(url => available.has(url)));
  } catch { /* Storage may be unavailable in private browsing. */ }
  for (const { rows } of groups) {
    for (const row of rows) {
      if (favorites.has(row.url)) row.node.querySelector('.star').setAttribute('aria-pressed', 'true');
    }
  }
  byId('savedCount').textContent = favorites.size;

  let selected = null;
  let savedOnly = false;
  let expanded = false;
  const isGallery = () => !selected && !savedOnly && !expanded && !search.value.trim();
  const teamCount = n => `${n.toLocaleString('en-US')} ${n === 1 ? 'team' : 'teams'}`;
  const anyOpen = () => groups.some(({ section }) => !section.hidden && section.open);

  function updateToggle() {
    toggle.textContent = anyOpen() ? 'Collapse all' : 'Expand all';
  }

  function filterTeams() {
    const query = normalize(search.value);
    const words = query ? query.split(' ') : search.value.trim() ? [search.value.trim()] : [];
    const gallery = isGallery();
    let total = 0;
    games.classList.toggle('gallery', gallery);
    for (const group of groups) {
      const { section, rows, gameWords, codes } = group;
      if (selected && selected !== group) {
        section.hidden = true;
        section.open = false;
        continue;
      }
      const terms = words.filter(word => !codes.includes(word) && !gameWords.some(part =>
        part === word || (word.length >= 3 && part.startsWith(word))));
      let count = 0;
      for (const row of rows) {
        const match = (!savedOnly || favorites.has(row.url)) && terms.every(word => row.name.includes(word));
        const hidden = !match;
        if (row.node.hidden !== hidden) row.node.hidden = hidden;
        if (match) count++;
      }
      total += count;
      group.label.textContent = teamCount(count);
      section.hidden = !count;
      section.open = !gallery && count > 0;
    }
    back.hidden = !selected;
    saved.setAttribute('aria-pressed', String(savedOnly));
    search.placeholder = selected ? `Search ${selected.name} teams…` : 'Search teams or games…';
    byId('viewTitle').hidden = !!selected;
    byId('viewTitle').textContent = savedOnly ? 'Saved teams' : query ? 'Results' : gallery ? 'Browse games' : 'All teams';
    byId('count').textContent = gallery ? '' : teamCount(total);
    toggle.hidden = !!selected || !total;
    updateToggle();
    empty.hidden = total > 0;
    if (!total) {
      const noSaves = savedOnly && !favorites.size;
      empty.querySelector('h2').textContent = noSaves ? 'No saved teams yet' : 'No teams found';
      empty.querySelector('p').textContent = noSaves ? 'Use the star beside a team to save it here.' :
        selected ? `No match in ${selected.name}. Try a shorter name or browse all games.` : 'Try another name or clear your filters.';
    }
  }

  // Only public directory state goes into links. Saved teams stay on this device.
  function syncUrl(push = false) {
    const url = new URL(location.href);
    const params = url.searchParams;
    if (search.value.trim()) params.set('search', search.value.trim());
    else params.delete('search');
    if (selected) params.set('game', selected.slug);
    else params.delete('game');
    try {
      if (push) history.pushState(null, '', url);
      else history.replaceState(null, '', url);
    } catch { /* A local file preview may not allow history changes. */ }
  }

  function restore() {
    const params = new URLSearchParams(location.search);
    search.value = params.get('search') || '';
    selected = groups.find(group => group.slug === params.get('game')) || null;
    expanded = savedOnly = false;
    filterTeams();
  }

  // Expand just the chosen illustration into the game header where supported.
  function changeView(summary, update) {
    if (!summary || !document.startViewTransition || !root.classList.contains('motion')) {
      update();
      return;
    }
    summary.style.viewTransitionName = 'featured-game';
    const transition = document.startViewTransition(update);
    transition.finished.finally(() => { summary.style.viewTransitionName = ''; });
  }

  function showDirectory() {
    const summary = selected?.section.querySelector('summary');
    changeView(summary, () => {
      selected = null;
      savedOnly = expanded = false;
      search.value = '';
      filterTeams();
      syncUrl();
      (summary || search).focus();
    });
  }

  function onSearch() {
    expanded = false;
    filterTeams();
    syncUrl();
    // Keep the first hit in view even when typing from deep in a long list.
    if (byId('main').getBoundingClientRect().top < 0) window.scrollTo(0, byId('main').offsetTop);
  }
  search.addEventListener('input', onSearch);
  byId('clear').addEventListener('click', () => {
    search.value = '';
    onSearch();
    search.focus();
  });
  window.addEventListener('popstate', restore);
  back.addEventListener('click', showDirectory);
  byId('reset').addEventListener('click', showDirectory);
  saved.addEventListener('click', () => {
    savedOnly = !savedOnly;
    expanded = false;
    selected = null;
    filterTeams();
    syncUrl();
  });
  toggle.addEventListener('click', () => {
    const open = !anyOpen();
    if (search.value.trim() || savedOnly) {
      for (const { section } of groups) section.open = open && !section.hidden;
      updateToggle();
    } else {
      expanded = open;
      filterTeams();
    }
  });
  games.addEventListener('toggle', updateToggle, true);

  let toastTimer;
  function notify(text) {
    const toast = byId('toast');
    clearTimeout(toastTimer);
    toast.textContent = text;
    toastTimer = setTimeout(() => { toast.textContent = ''; }, 2800);
  }

  function toggleFavorite(button) {
    const url = button.previousElementSibling.href;
    const add = !favorites.has(url);
    if (add) favorites.add(url);
    else favorites.delete(url);
    button.setAttribute('aria-pressed', String(add));
    byId('savedCount').textContent = favorites.size;
    try {
      localStorage.setItem(storageKey, JSON.stringify([...favorites]));
    } catch { notify('Changes to saved teams only last until you reload.'); }
    if (savedOnly) {
      filterTeams();
      saved.focus();
    }
  }

  async function copyTeamUrl(link) {
    try {
      await navigator.clipboard.writeText(link.href);
      link.classList.add('copied');
      notify(`✓ ${link.textContent} · Calendar URL copied`);
      setTimeout(() => link.classList.remove('copied'), 1800);
    } catch {
      window.prompt('Copy this calendar URL:', link.href);
    }
  }

  games.addEventListener('click', event => {
    const summary = event.target.closest('summary');
    if (summary && isGallery()) {
      event.preventDefault();
      changeView(summary, () => {
        selected = groups.find(group => group.section === summary.parentElement);
        filterTeams();
        syncUrl(true);
        summary.focus({ preventScroll: true });
        summary.scrollIntoView({ block: 'start' });
      });
      return;
    }
    const star = event.target.closest('.star');
    if (star) toggleFavorite(star);
    const link = event.target.closest('.team-card');
    if (link && !event.metaKey && !event.ctrlKey && !event.shiftKey && !event.altKey) {
      event.preventDefault();
      copyTeamUrl(link);
    }
  });

  document.addEventListener('click', event => {
    if (!guide.contains(event.target)) guide.open = false;
  });
  document.addEventListener('keydown', event => {
    if (event.altKey || event.metaKey || event.ctrlKey || event.isComposing) return;
    if (event.key === 'Escape' && guide.open) {
      guide.open = false;
      guide.querySelector('summary').focus();
    } else if (event.key === 'Escape' && event.target === search) {
      event.preventDefault();
      byId('clear').click();
    } else if (event.key === '/' && event.target !== search) {
      event.preventDefault();
      guide.open = false;
      search.focus();
      search.select();
    } else if (event.key === ' ' && event.target.matches('.team-card')) {
      event.preventDefault();
      if (!event.repeat) event.target.click();
    }
  });

  const motion = byId('motion');
  const preference = window.matchMedia('(prefers-reduced-motion: reduce)');
  function setMotion(enabled) {
    root.classList.toggle('motion', enabled);
    motion.title = enabled ? 'Pause animations' : 'Play animations';
    motion.setAttribute('aria-label', motion.title);
  }
  motion.addEventListener('click', () => setMotion(!root.classList.contains('motion')));
  preference.addEventListener('change', () => setMotion(!preference.matches));
  setMotion(!preference.matches);
  const stage = document.querySelector('.stage');
  const calendar = stage.querySelector('.calendar');
  stage.addEventListener('pointermove', event => {
    if (event.pointerType !== 'mouse' || !root.classList.contains('motion')) return;
    const rect = stage.getBoundingClientRect();
    calendar.style.setProperty('--x', `${(event.clientX / rect.width - .5) * 18}px`);
    calendar.style.setProperty('--y', `${((event.clientY - rect.top) / rect.height - .5) * 10}px`);
  });
  stage.addEventListener('pointerleave', () => {
    calendar.style.removeProperty('--x');
    calendar.style.removeProperty('--y');
  });

  restore();
  root.classList.add('js');
})();
