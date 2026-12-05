# @name Chanukah
# @desc Animated menorah, spinning dreidel & night-aware Chanukah humor (52x16 & 32x8)
# @version 1.9
# @config latitude text "Latitude (for auto local sunset)" default="" hint="e.g. 30.2672"
# @config longitude text "Longitude (for auto local sunset)" default="" hint="e.g. -97.7431"
# @config sundown_hour number "Fallback sunset hour (24h)" default=17 min=15 max=22
# @config sundown_minute number "Fallback sunset minute" default=0 min=0 max=59
# @config countdown_days number "Countdown days before Night 1" default=7 min=0 max=30
# @config test_night number "Test night (0=auto, 1-8=force)" default=0 min=0 max=8
# @config always_show bool "Always show (off-season preview)" default=false

import json

class Chanukah
  var start_ms
  var show_count
  var jokes
  var daytime_jokes
  var star_glyph
  var current_text
  var text_w
  var active_night
  var days_until
  var is_daytime
  var pre_night
  var candle_colors
  var dates

  # Interactive dreidel spin state (Select spins, Left/Right call your letter mid-spin)
  var dreidel_mode
  var dreidel_start_ms
  var dreidel_result
  var dreidel_pick
  var dreidel_short
  var dreidel_labels
  var dreidel_glyphs

  # Config values
  var latitude
  var longitude
  var sundown_hour
  var sundown_minute
  var eff_sun_hour
  var eff_sun_minute
  var sunset_day
  var sunset_retry_ticks
  var countdown_days
  var test_night
  var always_show

  def init()
    self.start_ms = 0
    self.show_count = 0
    self.active_night = 0
    self.days_until = -1
    self.is_daytime = false
    self.pre_night = 0
    self.current_text = ""
    self.text_w = 0
    self.dreidel_mode = false
    self.dreidel_start_ms = 0
    self.dreidel_result = 0
    self.dreidel_pick = -1
    self.dreidel_short = ["NUN", "GIMEL", "HAY", "SHIN"]

    self.latitude = store.get("latitude")
    if self.latitude == nil self.latitude = "" else self.latitude = str(self.latitude) end

    self.longitude = store.get("longitude")
    if self.longitude == nil self.longitude = "" else self.longitude = str(self.longitude) end

    self.sundown_hour = store.get("sundown_hour")
    if self.sundown_hour == nil self.sundown_hour = 17 end

    self.sundown_minute = store.get("sundown_minute")
    if self.sundown_minute == nil self.sundown_minute = 0 end

    self.eff_sun_hour = self.sundown_hour
    self.eff_sun_minute = self.sundown_minute
    self.sunset_day = -1
    self.sunset_retry_ticks = 0

    self.countdown_days = store.get("countdown_days")
    if self.countdown_days == nil self.countdown_days = 7 end

    self.test_night = store.get("test_night")
    if self.test_night == nil self.test_night = 0 end

    self.always_show = store.get("always_show")
    if self.always_show == nil self.always_show = false end

    # First night of Chanukah (evening of 25 Kislev) [month, day]
    self.dates = {
      2025: [12, 14],
      2026: [12, 4],
      2027: [12, 24],
      2028: [12, 12],
      2029: [12, 1],
      2030: [12, 20],
      2031: [12, 9],
      2032: [11, 27],
      2033: [12, 16],
      2034: [12, 6],
      2035: [12, 25]
    }

    # Festive wax colors for the 8 candles (right-to-left: Night 1..8)
    self.candle_colors = [
      0x2288FF, # Night 1: classic blue
      0xDDDDFF, # Night 2: white
      0x00CCFF, # Night 3: cyan
      0xAA44FF, # Night 4: purple
      0xFF44AA, # Night 5: pink
      0x22DD88, # Night 6: mint green
      0x44AAFF, # Night 7: sky blue
      0xFFFFFF  # Night 8: bright white
    ]

    # Night-specific funny lines (index 0 = Night 1 .. index 7 = Night 8)
    self.jokes = [
      [
        "1 CANDLE LIT! PACE YOURSELF ON THE LATKES!",
        "OIL LEVEL 100%. SOCKS RECEIVED: 1 PAIR.",
        "CHAG SAMEACH! STILL SPELLING CHANUKAH WRONG!"
      ],
      [
        "ALREADY SMELL LIKE FRIED POTATOES. NO REGRETS.",
        "APPLESAUCE VS SOUR CREAM. CHOOSE WISELY!",
        "2 CANDLES LIT. GELT SUPPLY CRITICALLY LOW."
      ],
      [
        "DREIDEL RIGGED? CALLING THE RABBI.",
        "3 CANDLES. HOUSE NOW 40% LATKE SMOKE.",
        "STILL NO PONY. JUST MORE CHOCOLATE COINS."
      ],
      [
        "HALFWAY THERE! BLOOD TYPE IS NOW CANOLA OIL.",
        "4 CANDLES. LANDLORD THINKS IT IS A FIRE HAZARD.",
        "SUFGANIYOT STATUS: JELLY ON MY SHIRT."
      ],
      [
        "OVER HALFWAY! RUNNING OUT OF MATCHING CANDLES.",
        "5 CANDLES. THE SHAMASH IS WORKING OVERTIME.",
        "SPUN SHIN 4 TIMES. DECLARING GELT BANKRUPTCY."
      ],
      [
        "6 CANDLES! ROOM NOW OFFICIALLY HEATED BY WAX.",
        "2 NIGHTS LEFT TO ARGUE HOW TO SPELL HANUKKAH.",
        "ATE 6 SUFGANIYOT. CALL IT A MIRACLE."
      ],
      [
        "ALMOST FULL BRIGHTNESS! SUNGLASSES RECOMMENDED.",
        "7 CANDLES. THE SMOKE DETECTOR IS NERVOUS.",
        "1 NIGHT LEFT! HIDE THE GOOD CHOCOLATE GELT!"
      ],
      [
        "ZOT CHANUKAH! FULL MENORAH! MAXIMUM LUMENS!",
        "ALL 8 LIT! MADE IT ON ONE TINY JUG OF OIL!",
        "GRAND FINALE! EAT EVERY LATKE IN THE HOUSE!"
      ]
    ]

    # General daytime "Happy Chanukah" jokes (6:00 AM to 30 min before sunset, Days 2-8)
    self.daytime_jokes = [
      "CHAG SAMEACH! LATKES FOR BREAKFAST COUNT AS HASHBROWNS!",
      "HAPPY CHANUKAH! SPINNING DREIDELS & FRYING POTATOES!",
      "DAYTIME PSA: APPLESAUCE & SOUR CREAM ARE BOTH RIGHT.",
      "CHAG SAMEACH! STILL FINDING GELT FOIL EVERYWHERE!",
      "HAPPY CHANUKAH! 8 DAYS OF LIGHT, LATKES & ZERO DIETS!",
      "PRESS SELECT TO SPIN THE DREIDEL! MAY GIMEL BE WITH YOU!",
      "SUFGANIYOT CHECK: POWDERED SUGAR ON YOUR SHIRT YET?",
      "FUN FACT: CHANUKAH HAS 16 VALID SPELLINGS. PROBABLY."
    ]

    # 9x11 pixel Star of David (Magen David) for daytime Happy Chanukah mode
    self.star_glyph = [
      "000010000",
      "000101000",
      "001000100",
      "111111111",
      "010000010",
      "001000100",
      "010000010",
      "111111111",
      "001000100",
      "000101000",
      "000010000"
    ]

    self.dreidel_labels = [
      "NUN! NOTHING!",
      "GIMEL! ALL GELT!",
      "HAY! TAKE HALF!",
      "SHIN! PAY UP!"
    ]

    # 3x5 pixel bitmaps for Hebrew letters: Nun, Gimel, Hay, Shin
    self.dreidel_glyphs = [
      ["011", "001", "001", "001", "111"], # Nun
      ["110", "010", "010", "111", "101"], # Gimel
      ["111", "001", "101", "101", "101"], # Hay
      ["101", "111", "111", "101", "111"]  # Shin
    ]

    self.update_calendar()
    self.pick_message()
  end

  def day_of_year(y, m, d)
    var mdays = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]
    var doy = mdays[m - 1] + d
    if m > 2 && ((y % 4 == 0 && y % 100 != 0) || (y % 400 == 0))
      doy += 1
    end
    return doy
  end

  def days_in_year(y)
    if (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0)
      return 366
    end
    return 365
  end

  def update_calendar()
    if self.test_night >= 1 && self.test_night <= 8
      self.active_night = self.test_night
      self.days_until = 0
      self.is_daytime = false
      self.pre_night = 0
      return
    end

    var y = year()
    var m = month()
    var d = day()
    var h = hour()

    var check_year = y
    if m == 1 && d <= 4
      check_year = y - 1
    end

    if !self.dates.contains(check_year)
      self.active_night = 0
      self.days_until = -1
      return
    end

    var start_md = self.dates[check_year]
    var start_doy = self.day_of_year(check_year, start_md[0], start_md[1])
    var today_doy = self.day_of_year(y, m, d)
    if check_year < y
      today_doy += self.days_in_year(check_year)
    end

    var diff = today_doy - start_doy
    var now_mins = h * 60 + minute()
    var sun_mins = self.eff_sun_hour * 60 + self.eff_sun_minute
    var past_sundown = (now_mins >= sun_mins)

    var night = 0
    if past_sundown
      night = diff + 1
    else
      night = diff
    end

    if night >= 1 && night <= 8
      self.active_night = night
      self.days_until = 0
      # After Night 1: daytime "Happy Chanukah" mode from 6:00 AM to 30 min before sunset
      if !past_sundown && now_mins >= 360
        if night == 8 || now_mins < (sun_mins - 30)
          self.is_daytime = true
          self.pre_night = 0
        else
          self.is_daytime = false
          self.pre_night = night + 1
        end
      else
        self.is_daytime = false
        self.pre_night = 0
      end
    elif diff < 0
      self.active_night = 0
      self.days_until = -diff
      self.is_daytime = false
      self.pre_night = 0
    elif diff == 0 && !past_sundown
      self.active_night = 0
      self.days_until = 0
      self.is_daytime = false
      self.pre_night = 0
    else
      self.active_night = 0
      self.days_until = -1
      self.is_daytime = false
      self.pre_night = 0
    end
  end

  def should_show()
    self.update_calendar()
    if self.active_night >= 1
      return true
    end
    if self.days_until >= 0 && self.days_until <= self.countdown_days
      return true
    end
    return self.always_show
  end

  def pick_message()
    if self.is_daytime
      var line = self.daytime_jokes[self.show_count % size(self.daytime_jokes)]
      self.current_text = line
    elif self.active_night >= 1
      var pool = self.jokes[self.active_night - 1]
      var line = pool[self.show_count % size(pool)]
      if height() >= 16
        self.current_text = line
      else
        self.current_text = "NIGHT " + str(self.active_night) + ": " + line
      end
    elif self.days_until == 0
      self.current_text = "CHANUKAH STARTS TONIGHT! PREPARE THE LATKES!"
    elif self.days_until == 1
      self.current_text = "1 DAY TIL CHANUKAH! FIND THE MENORAH!"
    elif self.days_until > 1
      self.current_text = str(self.days_until) + " DAYS TIL CHANUKAH! STOCK UP ON OIL!"
    else
      self.current_text = "CHAG SAMEACH! ALWAYS A GOOD DAY FOR LATKES!"
    end
    self.text_w = size(self.current_text) * 4
  end

  def on_show()
    self.update_calendar()
    self.start_ms = now_ms()
    self.dreidel_mode = false
    self.pick_message()
    self.show_count += 1
  end

  # Fetch today's local sunset from Open-Meteo when latitude & longitude are configured
  def fetch_sunset()
    if size(self.latitude) == 0 || size(self.longitude) == 0 return end
    var url = "https://api.open-meteo.com/v1/forecast?latitude=" + self.latitude + "&longitude=" + self.longitude + "&daily=sunset&timezone=auto&forecast_days=1"
    http.get(url, / body, status -> self.on_sunset(body, status))
  end

  def on_sunset(body, status)
    if body == nil return end
    var data = json.load(body)
    if !isinstance(data, map) return end
    var daily = data.find("daily")
    if !isinstance(daily, map) return end
    var arr = daily.find("sunset")
    if !isinstance(arr, list) || size(arr) == 0 return end
    var s = str(arr[0])
    # Expected ISO local string: "YYYY-MM-DDTHH:MM"
    if size(s) >= 16
      var sh = int(s[11 .. 12])
      var sm = int(s[14 .. 15])
      if sh >= 12 && sh <= 23 && sm >= 0 && sm <= 59
        self.eff_sun_hour = sh
        self.eff_sun_minute = sm
        self.sunset_day = day()
        self.update_calendar()
      end
    end
  end

  # Called ~once per second by AWTRIX NG (even when autoTransition is off / app is pinned)
  def loop()
    var d = day()
    if d >= 1 && self.sunset_day != d && size(self.latitude) > 0 && size(self.longitude) > 0
      if self.sunset_retry_ticks <= 0
        self.sunset_retry_ticks = 900 # retry every 15 min if offline/failed
        self.fetch_sunset()
      else
        self.sunset_retry_ticks -= 1
      end
    end

    var prev_night = self.active_night
    var prev_days = self.days_until
    var prev_daytime = self.is_daytime
    var prev_pre = self.pre_night
    self.update_calendar()
    if self.active_night != prev_night || self.days_until != prev_days || self.is_daytime != prev_daytime || self.pre_night != prev_pre
      self.pick_message()
      self.start_ms = now_ms()
    end
  end

  def duration()
    if self.dreidel_mode
      return 60000
    end
    # Countdown mode (pre-Chanukah or 30-min pre-sunset window): 10s countdown + 10s menorah
    if (self.active_night == 0 && self.days_until >= 0) || self.pre_night >= 2
      return 20000
    end
    var scroll_px = self.text_w + width()
    var scroll_ms = scroll_px * 52
    var total = 4400 + scroll_ms + 800
    if total < 10000 total = 10000 end
    if total > 24000 total = 24000 end
    return total
  end

  def on_button(btn)
    if btn == "select"
      self.dreidel_mode = true
      self.dreidel_start_ms = now_ms()
      self.dreidel_result = ((now_ms() / 7) + self.show_count) % 4
      self.dreidel_pick = -1
      return true
    elif btn == "left" || btn == "right"
      if self.dreidel_mode
        var dt = now_ms() - self.dreidel_start_ms
        if dt < 1600
          # Call your lucky letter while the dreidel spins!
          var step = (btn == "right") ? 1 : -1
          if self.dreidel_pick < 0
            self.dreidel_pick = (btn == "right") ? 1 : 0
          else
            self.dreidel_pick = (self.dreidel_pick + step + 4) % 4
          end
          # Slight spin nudge so calling affects the roll
          self.dreidel_result = ((now_ms() / 5) + self.dreidel_pick + self.show_count) % 4
        elif dt > 2000
          self.dreidel_mode = false
          self.start_ms = now_ms()
        end
      elif self.active_night == 0 && self.days_until >= 0
        # Toggle between Countdown (0-10s) and Menorah scene (10-20s)
        var el = now_ms() - self.start_ms
        self.start_ms = (el < 10000) ? (now_ms() - 10000) : now_ms()
      else
        var step = (btn == "right") ? 1 : -1
        var pool = (self.active_night >= 1) ? self.jokes[self.active_night - 1] : nil
        var n = (pool != nil) ? size(pool) : 1
        self.show_count = (self.show_count + step + n) % n
        self.pick_message()
        self.start_ms = now_ms() - 4400
      end
      return true
    end
    return false
  end

  def flame_color(idx, t)
    var phase = ((t / 70) + idx * 3) % 6
    if phase == 0 return 0xFF5500 end
    if phase == 1 return 0xFF8800 end
    if phase == 2 return 0xFFCC00 end
    if phase == 3 return 0xFFEE55 end
    if phase == 4 return 0xFFAA00 end
    return 0xFF7700
  end

  def effective_nights()
    var nights = self.active_night
    if nights == 0 && self.always_show
      nights = (self.show_count % 8) + 1
    end
    return nights
  end

  # ---------------- 52x16 (Ulanzi TC002) RENDERERS ----------------

  def draw_menorah_large(elapsed)
    var nights = self.effective_nights()

    # Twinkling stars in upper sky
    var st = (elapsed / 260) % 4
    var s1 = (st == 0 || st == 2) ? 0x112255 : 0x4488EE
    var s2 = (st == 1 || st == 3) ? 0x112255 : 0x4488EE
    pixel(1, 1, s1)
    pixel(3, 4, s2)
    pixel(50, 1, s2)
    pixel(48, 4, s1)
    pixel(1, 10, s2)
    pixel(50, 10, s1)

    var gold_hi  = 0xEEAA22
    var gold_mid = 0xBB770A
    var gold_dim = 0x6E4405

    # Stepped pedestal base (centered at x = 26)
    rect_fill(18, 15, 17, 1, gold_mid)
    rect_fill(21, 14, 11, 1, gold_hi)
    # Central stem
    rect_fill(25, 9, 3, 6, gold_hi)

    # Graceful curved branches
    rect_fill(11, 13, 31, 1, gold_dim)
    rect_fill(8, 12, 37, 1, gold_mid)
    rect_fill(6, 11, 41, 1, gold_hi)
    # Restore center stem highlight
    rect_fill(25, 11, 3, 4, gold_hi)

    # 8 candle x-positions: Night 1 (far right, x=46) to Night 8 (far left, x=6)
    var cx = [46, 41, 36, 31, 21, 16, 11, 6]

    # Golden cups for all 8 branches
    for i : 0 .. 7
      rect_fill(cx[i] - 1, 10, 3, 1, gold_hi)
      pixel(cx[i], 11, 0xFFCC44)
    end
    # Raised Shamash cup (x = 25..27, y = 8)
    rect_fill(25, 8, 3, 1, 0xFFCC44)

    # Shamash candle (x = 26, wax y = 4..7, flame y = 1..3)
    if nights > 0 || self.days_until == 0
      pixel(26, 7, 0x1166DD)
      pixel(26, 6, 0x3399FF)
      pixel(26, 5, 0xAADDFF)
      pixel(26, 4, 0xFFFFFF)
      if elapsed >= 150
        var sway = ((elapsed / 140) % 3) - 1
        pixel(26, 3, 0xFFFFCC)
        pixel(26, 2, self.flame_color(9, elapsed))
        pixel(26 + sway, 1, 0xFF6600)
        if (elapsed / 180) % 5 == 0
          pixel(26, 0, 0xFF4400)
        end
      end
    end

    # Light the N candles (leftmost/newest candle lights first)
    if nights > 0
      for i : 0 .. nights - 1
        var x = cx[i]
        var wax = self.candle_colors[i]
        # 4px tall candle wax (y = 6..9)
        pixel(x, 9, wax)
        pixel(x, 8, wax)
        pixel(x, 7, wax)
        pixel(x, 6, 0xEEEEEE)

        var order = (nights - 1) - i
        var lit_at = 420 + order * 170
        if elapsed >= lit_at
          var sway = (((elapsed / 130) + i) % 3) - 1
          # Soft warm halo beside flame
          pixel(x - 1, 4, 0x331400)
          pixel(x + 1, 4, 0x331400)
          # Bright core & animated tip
          pixel(x, 5, 0xFFFFCC)
          pixel(x, 4, self.flame_color(i, elapsed))
          pixel(x + sway, 3, 0xFF6600)
          if ((elapsed / 120) + i * 5) % 8 == 0
            pixel(x, 2, 0xFF4400)
          end
        end
      end
    end
  end

  def draw_dreidel_large(t, ox, oy)
    var frame = (t / 110) % 4
    var blue  = 0x2288FF
    var mid   = 0x55AAFF
    var hi    = 0xBBEEFF
    var gold  = 0xFFCC22

    # Handle (3px tall)
    rect_fill(ox + 4, oy, 2, 3, gold)
    # Shoulder
    rect_fill(ox + 2, oy + 3, 6, 1, mid)

    # Spinning body (y = oy+4 .. oy+10)
    if frame == 0 || frame == 2
      rect_fill(ox + 1, oy + 4, 8, 7, blue)
      rect_fill(ox + 2, oy + 4, 6, 1, mid)
      # Shimmering letter hint in center
      rect_fill(ox + 4, oy + 6, 2, 3, hi)
    elif frame == 1
      rect_fill(ox + 2, oy + 4, 6, 7, mid)
      rect_fill(ox + 4, oy + 5, 2, 5, 0xFFFFFF)
    else
      rect_fill(ox + 4, oy + 4, 2, 7, 0xFFFFFF)
    end

    # Tapered bottom tip
    rect_fill(ox + 2, oy + 11, 6, 1, blue)
    rect_fill(ox + 3, oy + 12, 4, 1, mid)
    rect_fill(ox + 4, oy + 13, 2, 1, gold)
  end

  def draw_glyph_2x(idx, ox, oy, col)
    var g = self.dreidel_glyphs[idx]
    for r : 0 .. 4
      var row_str = g[r]
      for c : 0 .. 2
        if row_str[c] == "1"
          rect_fill(ox + c * 2, oy + r * 2, 2, 2, col)
        end
      end
    end
  end

  def draw_phase2_large(scroll_t)
    var scroll_x = width() - (scroll_t / 52)
    var txt_col = (self.show_count % 2 == 0) ? 0xFFCC33 : 0x55CCFF

    # Bottom-right scrolling funny text (y = 14 baseline)
    text(scroll_x, 14, self.current_text, txt_col)

    # Mask left panel (x = 0..12) so scrolling text never collides with dreidel
    rect_fill(0, 0, 13, 16, 0x000000)

    # Subtle vertical divider
    rect_fill(12, 1, 1, 14, 0x102244)

    # Left panel: spinning dreidel
    self.draw_dreidel_large(scroll_t, 1, 1)

    # Top-right header: Night badge + compact 8px mini-menorah bar (x = 44..51)
    # Leaves x = 14..42 (29px) completely clear so "NIGHT 1".."NIGHT 8" never overlap
    var nights = self.effective_nights()
    if nights >= 1
      var lbl = "NIGHT " + str(nights)
      text(14, 6, lbl, 0x88DDFF)
      # Gold mini-menorah base bar at x = 44..51, y = 5
      rect_fill(44, 5, 8, 1, 0xAA6E08)
      # 8 compact candle pips right-to-left (x = 51 down to 44)
      for i : 0 .. 7
        var px = 51 - i
        if i < nights
          pixel(px, 2, self.flame_color(i, scroll_t))
          pixel(px, 3, self.candle_colors[i])
          pixel(px, 4, self.candle_colors[i])
        end
      end
    elif self.days_until == 0
      text(14, 6, "TONIGHT!", 0xFFCC33)
    elif self.days_until > 0
      text(14, 6, "CHANUKAH", 0x88DDFF)
    else
      text(14, 6, "CHANUKAH", 0x88DDFF)
    end
  end

  def draw_dreidel_game_large()
    var dt = now_ms() - self.dreidel_start_ms
    if dt < 1600
      var wobble = ((dt / 60) % 5) - 2
      if self.dreidel_pick >= 0
        self.draw_dreidel_large(dt * 2, 3 + wobble, 1)
        text(16, 6, "PICK:", 0x55CCFF)
        text(16, 14, "<" + self.dreidel_short[self.dreidel_pick] + ">", 0xFFCC22)
      else
        self.draw_dreidel_large(dt * 2, 21 + wobble, 1)
      end
    else
      var called_it = (self.dreidel_pick >= 0 && self.dreidel_pick == self.dreidel_result)
      var msg = self.dreidel_labels[self.dreidel_result]
      var mw = text_ink_width(msg)
      var st = dt - 1600
      var scroll_done = (mw + width() + 8) * 50
      var sx = width() - (st / 50)
      text(sx, 14, msg, called_it ? 0x44FF88 : 0xFFCC22)

      # Mask left panel & draw 2x Hebrew letter badge
      rect_fill(0, 0, 13, 16, 0x000000)
      rect_fill(1, 1, 10, 14, called_it ? 0x0B4A2A : 0x0B245A)
      self.draw_glyph_2x(self.dreidel_result, 3, 3, 0xFFFFFF)

      text(14, 6, called_it ? "CALLED IT!" : "DREIDEL!", called_it ? 0x44FF88 : 0x55CCFF)

      if st >= scroll_done
        self.dreidel_mode = false
        self.start_ms = now_ms()
      end
    end
  end

  # ---------------- 32x8 (Ulanzi TC001) FALLBACK RENDERERS ----------------

  def draw_menorah_small(elapsed)
    var nights = self.effective_nights()
    var star_t = (elapsed / 250) % 4
    var star_c1 = (star_t == 0 || star_t == 2) ? 0x113366 : 0x3377CC
    var star_c2 = (star_t == 1 || star_t == 3) ? 0x113366 : 0x3377CC
    pixel(0, 1, star_c1)
    pixel(31, 1, star_c2)
    pixel(1, 5, star_c2)
    pixel(30, 5, star_c1)

    rect_fill(11, 7, 9, 1, 0xAA6E08)
    rect_fill(6, 6, 19, 1, 0x664004)
    pixel(15, 6, 0xDD9911)
    pixel(15, 7, 0xDD9911)
    rect_fill(3, 5, 25, 1, 0xAA6E08)

    var cx = [27, 24, 21, 18, 12, 9, 6, 3]
    for i : 0 .. 7
      pixel(cx[i], 5, 0xDD9911)
    end
    pixel(15, 4, 0xDD9911)

    if nights > 0 || self.days_until == 0
      pixel(15, 3, 0x3399FF)
      pixel(15, 2, 0xCCEEFF)
      if elapsed >= 150
        pixel(15, 1, 0xFFFFAA)
        pixel(15, 0, self.flame_color(9, elapsed))
      end
    end

    if nights > 0
      for i : 0 .. nights - 1
        var x = cx[i]
        var wax = self.candle_colors[i]
        pixel(x, 4, wax)
        pixel(x, 3, wax)
        var order = (nights - 1) - i
        if elapsed >= 450 + order * 180
          pixel(x, 2, 0xFFFF99)
          pixel(x, 1, self.flame_color(i, elapsed))
          if ((elapsed / 120) + i * 5) % 9 == 0
            pixel(x, 0, 0xFF6600)
          end
        end
      end
    end
  end

  def draw_dreidel_small(t)
    var frame = (t / 120) % 4
    pixel(3, 0, 0xFFCC22)
    pixel(3, 1, 0xFFCC22)
    if frame == 0 || frame == 2
      rect_fill(1, 2, 5, 4, 0x2288FF)
      pixel(3, 3, 0x88CCFF)
      pixel(3, 4, 0x88CCFF)
    elif frame == 1
      rect_fill(2, 2, 3, 4, 0x88CCFF)
      pixel(3, 3, 0xFFFFFF)
    else
      rect_fill(3, 2, 1, 4, 0xFFFFFF)
    end
    rect_fill(2, 6, 3, 1, 0x2288FF)
    pixel(3, 7, 0xFFCC22)
  end

  def draw_glyph_small(idx, ox, oy, col)
    var g = self.dreidel_glyphs[idx]
    for r : 0 .. 4
      var row_str = g[r]
      for c : 0 .. 2
        if row_str[c] == "1"
          pixel(ox + c, oy + r, col)
        end
      end
    end
  end

  def draw_dreidel_game_small()
    var dt = now_ms() - self.dreidel_start_ms
    if dt < 1200
      var wobble = ((dt / 60) % 3) - 1
      var cx = 15 + wobble
      pixel(cx, 0, 0xFFCC22)
      pixel(cx, 1, 0xFFCC22)
      var w = ((dt / 70) % 2 == 0) ? 5 : 3
      rect_fill(cx - (w / 2), 2, w, 4, 0x2288FF)
      pixel(cx, 3, 0xFFFFFF)
      pixel(cx, 6, 0x2288FF)
      pixel(cx, 7, 0xFFCC22)
    else
      var called_it = (self.dreidel_pick >= 0 && self.dreidel_pick == self.dreidel_result)
      var msg = (called_it ? "CALLED IT! " : "") + self.dreidel_labels[self.dreidel_result]
      var mw = text_ink_width(msg)
      var st = dt - 1200
      var scroll_done = (mw + 32 + 8) * 55
      var sx = 32 - (st / 55)
      text(sx, 6, msg, called_it ? 0x44FF88 : 0xFFCC22)
      rect_fill(0, 0, 9, 8, 0x000000)
      rect_fill(1, 0, 7, 8, called_it ? 0x0B4A2A : 0x0A2255)
      self.draw_glyph_small(self.dreidel_result, 3, 1, 0xFFFFFF)
      if st >= scroll_done
        self.dreidel_mode = false
        self.start_ms = now_ms()
      end
    end
  end

  def pad2(n)
    if n < 10 return "0" + str(n) end
    return str(n)
  end

  def sunset_remaining_sec()
    var target = self.eff_sun_hour * 3600 + self.eff_sun_minute * 60
    var cur = hour() * 3600 + minute() * 60 + second()
    var rem = target - cur
    if rem < 0 return 0 end
    return rem
  end

  def draw_star_of_david_large(t, ox, oy)
    for r : 0 .. 10
      var row_str = self.star_glyph[r]
      for c : 0 .. 8
        if row_str[c] == "1"
          var wave = ((t / 90) + r + c) % 10
          var col = 0x2288FF
          if wave == 0 || wave == 1
            col = 0xFFFFFF
          elif wave == 2 || wave == 3
            col = 0x66CCFF
          elif wave == 6
            col = 0xFFCC33
          end
          pixel(ox + c, oy + r, col)
        end
      end
    end
  end

  def draw_daytime_intro_large(t)
    # Left panel: shimmering Star of David + subtle divider
    self.draw_star_of_david_large(t, 2, 2)
    rect_fill(12, 1, 1, 14, 0x102244)

    # Right panel (x = 14..51, 38px wide): static centered HAPPY / CHANUKAH
    var top_line = "HAPPY"
    var bot_line = "CHANUKAH"
    var top_x = 14 + (38 - text_ink_width(top_line)) / 2
    var bot_x = 14 + (38 - text_ink_width(bot_line)) / 2
    text(top_x, 6, top_line, 0xFFCC33)
    text(bot_x, 14, bot_line, 0x55CCFF)

    # Subtle twinkling corner sparkles
    var st = (t / 240) % 4
    var s1 = (st == 0 || st == 2) ? 0x112255 : 0xFFCC33
    var s2 = (st == 1 || st == 3) ? 0x112255 : 0x55CCFF
    pixel(15, 1, s1)
    pixel(50, 1, s2)
    pixel(15, 7, s2)
    pixel(50, 7, s1)
  end

  def draw_daytime_scroll_large(scroll_t)
    var scroll_x = width() - (scroll_t / 52)
    var txt_col = (self.show_count % 2 == 0) ? 0xFFCC33 : 0x55CCFF

    # Bottom-right scrolling daytime Chanukah humor
    text(scroll_x, 14, self.current_text, txt_col)

    # Mask left panel & draw spinning dreidel
    rect_fill(0, 0, 13, 16, 0x000000)
    rect_fill(12, 1, 1, 14, 0x102244)
    self.draw_dreidel_large(scroll_t, 1, 1)

    # Top-right header: centered CHANUKAH with twinkling gold stars
    var hdr = "CHANUKAH"
    var hx = 14 + (38 - text_ink_width(hdr)) / 2
    text(hx, 6, hdr, 0x88DDFF)
    var st = (scroll_t / 260) % 2
    pixel(14, 3, st == 0 ? 0xFFCC33 : 0x3366AA)
    pixel(51, 3, st == 1 ? 0xFFCC33 : 0x3366AA)
  end

  def draw_countdown_large(t)
    # Left panel: spinning dreidel + subtle divider
    self.draw_dreidel_large(t, 1, 1)
    rect_fill(12, 1, 1, 14, 0x102244)

    # Right panel (x = 14..51, 38px wide): static, centered, no scrolling
    var top_line = ""
    var bot_line = (self.pre_night >= 2) ? ("NIGHT " + str(self.pre_night)) : "CHANUKAH"
    if self.days_until == 0 || self.pre_night >= 2
      var rem = self.sunset_remaining_sec()
      if rem == 0
        # Sunset reached! Seamlessly transition into tonight's candle lighting
        self.update_calendar()
        self.pick_message()
        self.start_ms = now_ms()
        return
      end
      if rem >= 60
        var rh = rem / 3600
        var rm = (rem % 3600) / 60
        top_line = self.pad2(rh) + ":" + self.pad2(rm) + " TO"
      else
        top_line = self.pad2(rem) + "S TO"
      end
    elif self.days_until == 1
      top_line = "1 DAY TO"
    elif self.days_until < 10
      top_line = str(self.days_until) + " DAYS TO"
    else
      top_line = str(self.days_until) + " DAYS"
    end

    var top_x = 14 + (38 - text_ink_width(top_line)) / 2
    var bot_x = 14 + (38 - text_ink_width(bot_line)) / 2
    if top_x < 14 top_x = 14 end
    if bot_x < 14 bot_x = 14 end

    text(top_x, 6, top_line, 0xFFCC33)
    text(bot_x, 14, bot_line, 0x55CCFF)
  end

  def draw_countdown_small(t)
    self.draw_dreidel_small(t)
    var msg = ""
    if self.days_until == 0
      var rem = self.sunset_remaining_sec()
      if rem == 0
        self.update_calendar()
        self.pick_message()
        self.start_ms = now_ms()
        return
      end
      var rh = rem / 3600
      var rm = (rem % 3600) / 60
      msg = self.pad2(rh) + ":" + self.pad2(rm)
    elif self.days_until == 1
      msg = "1 DAY"
    else
      msg = str(self.days_until) + " DAYS"
    end
    var tx = 9 + (23 - text_ink_width(msg)) / 2
    if tx < 9 tx = 9 end
    text(tx, 6, msg, 0xFFCC33)
  end

  def draw()
    clear()
    var is_large = (width() >= 48 && height() >= 16)

    if self.dreidel_mode
      if is_large
        self.draw_dreidel_game_large()
      else
        self.draw_dreidel_game_small()
      end
      return
    end

    var elapsed = now_ms() - self.start_ms

    # Countdown mode (before Night 1, or 30 min before sunset for Nights 2-8):
    # cycle 10s static countdown <-> 10s menorah
    if (self.active_night == 0 && self.days_until >= 0) || self.pre_night >= 2
      if (elapsed / 10000) % 2 == 0
        if is_large
          self.draw_countdown_large(elapsed)
        else
          self.draw_countdown_small(elapsed)
        end
      else
        if is_large
          self.draw_menorah_large(elapsed % 10000)
        else
          self.draw_menorah_small(elapsed % 10000)
        end
      end
      return
    end

    # Daytime "Happy Chanukah" mode (6:00 AM to 30 min before sunset, Days 2-8)
    if self.is_daytime
      if elapsed < 5000
        if is_large
          self.draw_daytime_intro_large(elapsed)
        else
          self.draw_dreidel_small(elapsed)
          text(10, 6, "CHANUKAH", 0xFFCC33)
        end
        return
      end

      var dscroll_t = elapsed - 5000
      var dscroll_done = (self.text_w + width() + 16) * 52
      if dscroll_t >= dscroll_done
        self.show_count += 1
        self.pick_message()
        self.start_ms = now_ms()
        return
      end

      if is_large
        self.draw_daytime_scroll_large(dscroll_t)
      else
        var dsx = 32 - (dscroll_t / 55)
        var dcol = (self.show_count % 2 == 0) ? 0xFFCC33 : 0x55CCFF
        text(dsx, 6, self.current_text, dcol)
        rect_fill(0, 0, 9, 8, 0x000000)
        self.draw_dreidel_small(dscroll_t)
      end
      return
    end

    if elapsed < 4400
      if is_large
        self.draw_menorah_large(elapsed)
      else
        self.draw_menorah_small(elapsed)
      end
      return
    end

    var scroll_t = elapsed - 4400
    var scroll_done_ms = (self.text_w + width() + 16) * 52
    if scroll_t >= scroll_done_ms
      # Loop cleanly when app stays pinned on screen (autoTransition: false)
      self.show_count += 1
      self.pick_message()
      self.start_ms = now_ms()
      return
    end

    if is_large
      self.draw_phase2_large(scroll_t)
    else
      var scroll_x = 32 - (scroll_t / 55)
      var txt_col = (self.show_count % 2 == 0) ? 0xFFCC33 : 0x55CCFF
      text(scroll_x, 6, self.current_text, txt_col)
      rect_fill(0, 0, 9, 8, 0x000000)
      self.draw_dreidel_small(scroll_t)
    end
  end
end

return Chanukah()
