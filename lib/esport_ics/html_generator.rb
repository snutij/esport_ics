# frozen_string_literal: true

require "erb"

module EsportIcs
  class HtmlGenerator
    ICS_DIR = "ics"
    OUTPUT_FILE = "index.html"
    GITHUB_RAW_URL = "https://raw.githubusercontent.com/snutij/esport_ics/main/ics"

    # Ordered by popularity (viewership/player base)
    GAME_ORDER = [
      "league_of_legends",
      "counter_strike",
      "mobile_legends",
      "valorant",
      "dota_2",
      "pubg",
      "rainbow_six_siege",
      "king_of_glory",
      "overwatch_2",
      "call_of_duty_mw",
      "rocket_league",
      "ea_sports_fc",
      "starcraft_2",
      "starcraft_brood_war",
      "league_of_legends_wildrift",
    ].freeze

    GAME_CONFIG = {
      "call_of_duty_mw" => { name: "Call of Duty", accent: "#f6a800" },
      "counter_strike" => { name: "Counter-Strike 2", accent: "#de9b35" },
      "dota_2" => { name: "Dota 2", accent: "#e8503b" },
      "ea_sports_fc" => { name: "EA Sports FC", accent: "#27d894" },
      "king_of_glory" => { name: "King of Glory", accent: "#e6a817" },
      "league_of_legends" => { name: "League of Legends", accent: "#c9aa71" },
      "league_of_legends_wildrift" => { name: "LoL Wild Rift", accent: "#1ca5b8" },
      "mobile_legends" => { name: "Mobile Legends: Bang Bang", accent: "#5b7bff" },
      "overwatch_2" => { name: "Overwatch 2", accent: "#fa9c1e" },
      "pubg" => { name: "PUBG", accent: "#f2a900" },
      "rainbow_six_siege" => { name: "Rainbow Six Siege", accent: "#8a8a8a" },
      "rocket_league" => { name: "Rocket League", accent: "#0088e0" },
      "starcraft_2" => { name: "StarCraft 2", accent: "#00bfff" },
      "starcraft_brood_war" => { name: "StarCraft: Brood War", accent: "#cc6600" },
      "valorant" => { name: "Valorant", accent: "#ff4655" },
    }.freeze

    def initialize
      @games = {}
    end

    def build!
      scan_ics_directory
      self
    end

    def write!
      File.write(OUTPUT_FILE, generate_html)
      self
    end

    private

    def scan_ics_directory
      @games.clear
      Dir.glob("#{ICS_DIR}/*").each do |game_dir|
        next unless File.directory?(game_dir)

        game_slug = File.basename(game_dir)
        teams = Dir.glob("#{game_dir}/*.ics").map do |ics_file|
          team_slug = File.basename(ics_file, ".ics")
          team_name = team_slug.split("-").map(&:capitalize).join(" ")
          { slug: team_slug, name: team_name }
        end.sort_by { |t| t[:name].downcase }

        @games[game_slug] = teams if teams.any?
      end
    end

    def generate_html
      <<~HTML
        <!DOCTYPE html>
        <html lang="en">
        <head>
          <meta charset="UTF-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
          <title>Esport ICS Calendars — Free Esports Schedules for Google Calendar, Apple Calendar & Outlook</title>
          <meta name="description" content="Free ICS calendar subscriptions for esports teams. Track schedules for League of Legends, Counter-Strike, Valorant, Dota 2 and more in Google Calendar, Apple Calendar or Outlook.">
          <link rel="canonical" href="https://esport-ics.pages.dev/">
          <meta name="robots" content="index, follow">
          <meta name="theme-color" content="#080b17">
          <link rel="icon" href="data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'><rect width='32' height='32' rx='6' fill='%2306080c'/><rect x='4' y='8' width='24' height='20' rx='3' fill='none' stroke='%2300e5ff' stroke-width='2'/><rect x='4' y='8' width='24' height='6' rx='3' fill='%2300e5ff'/><rect x='9' y='3' width='2' height='8' rx='1' fill='%2300e5ff'/><rect x='21' y='3' width='2' height='8' rx='1' fill='%2300e5ff'/><polygon points='16,17 17.5,20 21,20.5 18.5,23 19,26.5 16,25 13,26.5 13.5,23 11,20.5 14.5,20' fill='%2300e5ff'/></svg>">
          <link rel="preconnect" href="https://fonts.googleapis.com" fetchpriority="high">
          <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
          <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Rajdhani:wght@700&family=Exo+2:wght@400;600&display=swap" media="print" onload="this.media='all'">
          <noscript><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Rajdhani:wght@700&family=Exo+2:wght@400;600&display=swap"></noscript>
          <meta property="og:title" content="Esport ICS Calendars">
          <meta property="og:description" content="Free ICS calendar subscriptions for esports. Track your favorite teams in any calendar app.">
          <meta property="og:type" content="website">
          <meta property="og:url" content="https://esport-ics.pages.dev/">
          <meta property="og:image" content="https://raw.githubusercontent.com/snutij/esport_ics/main/og-image.png">
          <meta property="og:image:width" content="1200">
          <meta property="og:image:height" content="630">
          <meta name="twitter:card" content="summary_large_image">
          <meta name="twitter:title" content="Esport ICS Calendars">
          <meta name="twitter:description" content="Free ICS calendar subscriptions for esports. Track your favorite teams in any calendar app.">
          <meta name="twitter:image" content="https://raw.githubusercontent.com/snutij/esport_ics/main/og-image.png">
          <script type="application/ld+json">
          {
            "@context": "https://schema.org",
            "@type": "WebSite",
            "name": "Esport ICS Calendars",
            "url": "https://esport-ics.pages.dev/",
            "description": "Free ICS calendar subscriptions for esports teams."
          }
          </script>
          <style>
            #{web_asset("arena.css")}
            #{web_asset("choreography.css")}
          </style>
        </head>
        <body>
          <a href="#main" class="skip-link">Skip to content</a>
          #{generate_svg_symbols}
          #{web_asset("scenes.svg")}
          #{generate_header}
          <main class="wrap" id="main">
            #{generate_search}
            <div id="games">
              #{generate_games}
            </div>
          </main>
          #{generate_footer}
          <script>#{web_asset("directory.js")}</script>
        </body>
        </html>
      HTML
    end

    # Inline local assets at build time. Pages still only needs index.html.
    def web_asset(filename)
      File.read(File.join(__dir__, "web", filename), encoding: "UTF-8")
    end

    def generate_svg_symbols
      <<~HTML
        <svg xmlns="http://www.w3.org/2000/svg" width="0" height="0" style="position:absolute" aria-hidden="true">
          <symbol id="icon-copy" viewBox="0 0 16 16">
            <path d="M0 6.75C0 5.784.784 5 1.75 5h1.5a.75.75 0 0 1 0 1.5h-1.5a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-1.5a.75.75 0 0 1 1.5 0v1.5A1.75 1.75 0 0 1 9.25 16h-7.5A1.75 1.75 0 0 1 0 14.25Z"/>
            <path d="M5 1.75C5 .784 5.784 0 6.75 0h7.5C15.216 0 16 .784 16 1.75v7.5A1.75 1.75 0 0 1 14.25 11h-7.5A1.75 1.75 0 0 1 5 9.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
          </symbol>
          <symbol id="icon-chevron" viewBox="0 0 16 16">
            <path d="M12.78 5.22a.75.75 0 0 1 0 1.06l-4.25 4.25a.75.75 0 0 1-1.06 0L3.22 6.28a.75.75 0 0 1 1.06-1.06L8 8.94l3.72-3.72a.75.75 0 0 1 1.06 0Z"/>
          </symbol>
          <symbol id="icon-github" viewBox="0 0 16 16">
            <path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.013 8.013 0 0016 8c0-4.42-3.58-8-8-8z"/>
          </symbol>
          <symbol id="icon-book" viewBox="0 0 24 24">
            <path d="M12 6Q8 3 2 5V19Q8 17 12 20Q16 17 22 19V5Q16 3 12 6V20" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/>
          </symbol>
          <symbol id="icon-star" viewBox="0 0 24 24">
            <path d="M12 2 15 9 22 9 16.6 14 18.3 21 12 17 5.7 21 7.4 14 2 9 9 9Z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"/>
          </symbol>
          <symbol id="icon-search" viewBox="0 0 24 24">
            <g fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round">
              <circle cx="10.5" cy="10.5" r="7.5"/><path d="M16 16L22 22"/>
            </g>
          </symbol>
        </svg>
      HTML
    end

    def generate_header
      team_count = @games.values.sum(&:size)
      <<~HTML
        <header>
          <div class="wrap topbar">
            <div class="metrics">
              <span class="sync">Hourly sync</span>
              <span>#{@games.size} games</span>
              <span>#{team_count} team calendars</span>
            </div>
            #{generate_tutorial}
            <button class="icon-btn interactive" id="motion" type="button" aria-label="Pause animations" title="Pause animations">
              <svg width="18" height="18" viewBox="0 0 18 18" fill="currentColor" aria-hidden="true">
                <path class="pause" d="M4 3H7V15H4ZM11 3H14V15H11Z"/>
                <path class="play" d="M4 2L16 9L4 16Z"/>
              </svg>
            </button>
            <a class="icon-btn" href="https://github.com/snutij/esport_ics" aria-label="View on GitHub" title="View on GitHub" target="_blank" rel="noopener noreferrer">
              <svg width="21" height="21" fill="currentColor" aria-hidden="true"><use href="#icon-github"/></svg>
            </a>
          </div>
          <div class="stage">
            <div class="wrap hero">
              <div class="intro">
                <h1><span class="sr-only">Esport ICS Calendars</span>#{web_asset("wordmark.svg")}</h1>
                <p class="tagline">Every match. Every team.<br><strong>Right in your calendar.</strong></p>
                <p class="apps"><span>Google Calendar</span><span>Apple Calendar</span><span>Outlook</span></p>
              </div>
              #{web_asset("calendar.svg")}
            </div>
          </div>
        </header>
      HTML
    end

    def generate_tutorial
      <<~HTML
        <details class="tutorial collapsed">
          <summary>
            <svg width="18" height="18" aria-hidden="true"><use href="#icon-book"/></svg>
            Add a team calendar
            <svg class="chevron" width="14" height="14" fill="currentColor" aria-hidden="true"><use href="#icon-chevron"/></svg>
          </summary>
          <div class="guide">
            <h2>1. Copy the calendar link</h2>
            <p>Choose a game, then select your team to copy its .ics URL. The star saves a shortcut on this device.</p>
            <h2>2. Subscribe in your app</h2>
            <p>Paste the URL into a subscription, rather than importing a file, to get schedule changes.</p>
            <ul class="desktop-calendar-instructions">
              <li><strong>Google Calendar:</strong> Other calendars → + → From URL.</li>
              <li><strong>Apple Calendar:</strong> File → New Calendar Subscription.</li>
              <li><strong>Outlook:</strong> Add calendar → Subscribe from web.</li>
            </ul>
            <ul class="mobile-calendar-instructions">
              <li><strong>iPhone / iPad:</strong> Calendars → Add Calendar → Add Subscription Calendar.</li>
              <li><strong>Android:</strong> Add the URL on the Google Calendar website in desktop mode. It syncs to the app.</li>
            </ul>
          </div>
        </details>
      HTML
    end

    def generate_search
      <<~HTML
        <div class="controls interactive">
          <div class="toolbar" role="search">
            <div class="field">
              <svg width="22" height="22" aria-hidden="true"><use href="#icon-search"/></svg>
              <label for="search" class="sr-only">Search teams or games</label>
              <input class="search-input" id="search" type="search" placeholder="Search teams or games…" autocomplete="off" spellcheck="false" aria-keyshortcuts="/" aria-controls="games">
              <kbd aria-hidden="true">/</kbd>
              <button type="button" class="icon-btn" id="clear" aria-label="Clear search">×</button>
            </div>
            <button class="saved" id="saved" type="button" aria-pressed="false" aria-label="Show saved teams" title="Show saved teams">
              <svg width="19" height="19" aria-hidden="true"><use href="#icon-star"/></svg>
              <span>Saved</span> <span id="savedCount">0</span>
            </button>
          </div>
          <div class="bar">
            <button type="button" id="back" hidden>← All games</button>
            <h2 id="viewTitle">Browse games</h2>
            <span id="count" role="status"></span>
            <button type="button" id="toggleAll" aria-controls="games">Expand all</button>
          </div>
        </div>
        <noscript>Choose a game and copy a team’s link to subscribe in your calendar app.</noscript>
        <div id="empty" hidden>
          <h2></h2>
          <p></p>
          <button type="button" id="reset">Browse all games</button>
        </div>
      HTML
    end

    def generate_games
      sorted_games = @games.sort_by { |slug, _| GAME_ORDER.index(slug) || 999 }

      sorted_games.map do |game_slug, teams|
        config = GAME_CONFIG[game_slug] || { name: game_slug, accent: "#58a6ff" }
        generate_game_section(game_slug, teams, config)
      end.join("\n")
    end

    def generate_game_section(game_slug, teams, config)
      scene = GAME_CONFIG.key?(game_slug) ? game_slug : "default"
      folder = "#{GITHUB_RAW_URL}/#{ERB::Util.url_encode(game_slug)}"
      teams_html = teams.map { |team| generate_team(team, folder) }.join

      <<~HTML
        <details class="game" data-game="#{ERB::Util.html_escape(game_slug)}" style="--accent: #{config[:accent]}">
          <summary>
            <svg class="scene" viewBox="0 0 320 144" preserveAspectRatio="xMaxYMid slice" aria-hidden="true"><use href="#scene-#{scene}"/></svg>
            <span class="game-name">#{ERB::Util.html_escape(config[:name])}</span>
            <span class="game-count">#{teams.size} #{teams.size == 1 ? "team" : "teams"}</span>
            <svg class="chevron" width="16" height="16" fill="currentColor" aria-hidden="true"><use href="#icon-chevron"/></svg>
          </summary>
          <p class="copy-tip interactive">Select a team to copy its calendar URL.</p>
          <ul class="teams-grid">#{teams_html}</ul>
        </details>
      HTML
    end

    def generate_team(team, folder)
      name = ERB::Util.html_escape(team[:name])
      url = "#{folder}/#{ERB::Util.url_encode(team[:slug])}.ics"
      <<~HTML
        <li>
          <a class="team-card" href="#{url}" aria-label="Copy calendar URL for #{name}" title="Copy calendar URL"><span>#{name}</span><svg width="15" height="15" aria-hidden="true"><use href="#icon-copy"/></svg></a>
          <button type="button" class="star interactive" aria-label="Save #{name}" aria-pressed="false"><svg width="17" height="17" aria-hidden="true"><use href="#icon-star"/></svg></button>
        </li>
      HTML
    end

    def generate_footer
      <<~HTML
        <footer class="wrap">
          <p>Calendars auto-update every hour. Your app’s refresh time may vary.</p>
          <p>Match data by <a href="https://pandascore.co/">PandaScore</a> · <a href="https://github.com/snutij/esport_ics">GitHub</a></p>
        </footer>
        <div id="toast" role="status" aria-atomic="true"></div>
      HTML
    end
  end
end
