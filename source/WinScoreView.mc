import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Composes a two-digit win-score value; 0 means "off". Shared by the view
// (to render) and the delegate (to confirm), kept as a plain function so it's
// reachable from source-test without any WatchUi involved.
function winScoreValue(tens as Number, ones as Number) as Number? {
  var value = tens * 10 + ones;
  return value == 0 ? null : value;
}

// A digit wrapped by 1 within 0-9, used for both tens and ones.
function wrapDigit(digit as Number, delta as Number) as Number {
  return (digit + delta + 10) % 10;
}

// Touchscreen devices (venu sq, venu x1, ...) have no physical select
// button, so the win-score screen also draws an on-screen OK button there.
function isTouchScreen() as Boolean {
  return System.getDeviceSettings().isTouchScreen;
}

// OK button bounds ([x0, y0, x1, y1]) in screen coordinates. A plain
// function (not tied to a dc) so WinScoreDelegate can hit-test a tap against
// the same rectangle onUpdate draws, without needing a Dc of its own.
function okButtonBounds() as Array<Number> {
  var width = System.getDeviceSettings().screenWidth;
  var height = System.getDeviceSettings().screenHeight;
  var buttonWidth = (width * 44) / 100;
  var buttonHeight = (height * 14) / 100;
  var x0 = (width - buttonWidth) / 2;
  var y0 = (height * 80) / 100;
  return [x0, y0, x0 + buttonWidth, y0 + buttonHeight];
}

// Custom win-score entry screen: replaces the stock WatchUi.Picker (see
// CLAUDE.md) with a plain View so onUpdate fully owns the frame instead of
// fighting a system widget's internal repaint. Two big digits, black-on-white
// like the score screen, with up/down arrows over whichever digit (tens
// first, then ones) is focused. WinScoreDelegate drives _tens / _ones /
// _focusOnes and calls requestUpdate() after each change.
class WinScoreView extends WatchUi.View {
  private var _tens as Number;
  private var _ones as Number;
  private var _focusOnes as Boolean = false;
  private var _countDown as Boolean;

  function initialize(current as Number?, countDown as Boolean) {
    View.initialize();
    var value = current == null ? 0 : current;
    self._tens = value / 10;
    self._ones = value % 10;
    self._countDown = countDown;
  }

  function getTens() as Number {
    return _tens;
  }

  function getOnes() as Number {
    return _ones;
  }

  // Hybrid analog-digital watches (Instinct Crossover and siblings) overlay
  // real physical hands across the whole digital area, right through the
  // big tens/ones digits. Park them out of the way while this screen is up
  // (SimpScoreView does the same for the score screen); `has`-guarded since
  // setClockHandPosition is API 3.3.0 and non-hybrid devices don't have it.
  function onShow() as Void {
    if (self has :setClockHandPosition) {
      setClockHandPosition({
        :clockState => WatchUi.ANALOG_CLOCK_STATE_RESTING,
      });
    }
  }

  function onHide() as Void {
    if (self has :setClockHandPosition) {
      setClockHandPosition({
        :clockState => WatchUi.ANALOG_CLOCK_STATE_SYSTEM_TIME,
      });
    }
  }

  function bumpFocused(delta as Number) as Void {
    if (_focusOnes) {
      _ones = wrapDigit(_ones, delta);
    } else {
      _tens = wrapDigit(_tens, delta);
    }
  }

  // Returns false if already on the ones digit (caller then confirms).
  function focusOnes() as Boolean {
    if (_focusOnes) {
      return false;
    }
    _focusOnes = true;
    return true;
  }

  // Returns false if already on the tens digit (caller then cancels).
  function focusTens() as Boolean {
    if (!_focusOnes) {
      return false;
    }
    _focusOnes = false;
    return true;
  }

  function onUpdate(dc as Dc) as Void {
    // Own the whole frame: no layout, no system widget underneath to leave
    // stale content behind (the bug that sank the earlier Picker subclass).
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
    dc.clear();

    var width = dc.getWidth();
    var height = dc.getHeight();

    // Title placement follows the same left-inset-on-Instinct / centred-
    // elsewhere convention as the menu and the old picker (centreTitles() /
    // titleInset(), from SimpScoreMenuDelegate.mc) so it clears the physical
    // sub-screen on the semi-octagon watches.
    if (centreTitles()) {
      dc.drawText(
        width / 2,
        (height * 12) / 100,
        Graphics.FONT_TINY,
        winScoreMenuLabel(_countDown),
        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
      );
    } else {
      // A little further right than titleInset() alone: this screen's title
      // sits over blank space (no sub-screen circle to clear at this height),
      // so it can sit closer to centre than the menu title does. Lower than
      // the centred title too: on the semi-octagon watches it read as too
      // close to the top edge.
      dc.drawText(
        titleInset() + (width * 4) / 100,
        (height * 18) / 100,
        Graphics.FONT_TINY,
        winScoreMenuLabel(_countDown),
        Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
      );
    }

    var text = Lang.format("$1$$2$", [_tens, _ones]);
    var font = Graphics.FONT_NUMBER_HOT;
    var textDims = dc.getTextDimensions(text, font);
    var textWidth = textDims[0];

    // Hybrid analog-digital watches (Instinct Crossover and siblings) have
    // a physical hand hub fixed dead-centre on the screen. Parking the
    // hands (see onShow/onHide) moves the hands themselves out of the way,
    // but not the hub they pivot on — it still sits right on top of a
    // centred number, so push the number down below it here instead. Same
    // `has`-check as onShow/onHide: only devices with real analog hands
    // implement setClockHandPosition at all.
    var textY =
      self has :setClockHandPosition ? (height * 68) / 100 : height / 2;
    dc.drawText(
      width / 2,
      textY,
      font,
      text,
      Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
    );

    // Up/down arrows above and below the focused digit, echoing the stock
    // Picker's scroll arrows: tens is the left half of the glyph box, ones
    // the right half.
    var textX = (width - textWidth) / 2;
    var digitWidth = textWidth / 2;
    var centerX = _focusOnes
      ? textX + digitWidth + digitWidth / 2
      : textX + digitWidth / 2;
    var textTop = textY - textDims[1] / 2;
    var textBottom = textY + textDims[1] / 2;
    var gap = (height * 2) / 100;
    var arrowHeight = (height * 5) / 100;
    var arrowHalfWidth = (digitWidth * 15) / 100;

    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.fillPolygon(
      [
        [centerX, textTop - gap - arrowHeight],
        [centerX - arrowHalfWidth, textTop - gap],
        [centerX + arrowHalfWidth, textTop - gap],
      ] as Array<Graphics.Point2D>
    );
    dc.fillPolygon(
      [
        [centerX, textBottom + gap + arrowHeight],
        [centerX - arrowHalfWidth, textBottom + gap],
        [centerX + arrowHalfWidth, textBottom + gap],
      ] as Array<Graphics.Point2D>
    );

    // Touchscreen devices have no physical select button, so add an
    // on-screen OK button that does the same thing as one (see onTap in
    // WinScoreDelegate).
    if (isTouchScreen()) {
      var bounds = okButtonBounds();
      dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
      dc.fillRoundedRectangle(
        bounds[0],
        bounds[1],
        bounds[2] - bounds[0],
        bounds[3] - bounds[1],
        (bounds[3] - bounds[1]) / 2
      );
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      dc.drawText(
        (bounds[0] + bounds[2]) / 2,
        (bounds[1] + bounds[3]) / 2,
        Graphics.FONT_TINY,
        menuString(Rez.Strings.button_ok),
        Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
      );
    }
  }
}
