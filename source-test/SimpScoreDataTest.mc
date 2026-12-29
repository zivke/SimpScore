import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Test;

// Unit tests for SimpScoreData. Compiled only through monkey-test.jungle
// (source + source-test, built with -t); run with `make test`.
// Each (:test) function returns true to pass.

(:test)
function pointsGoToTheRightSide(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.addHomePoint();
  data.addHomePoint();
  data.addAwayPoint();
  return data.getHomeScore() == 2 && data.getAwayScore() == 1;
}

(:test)
function undoIsLastInFirstOut(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.addHomePoint(); // 1-0
  data.addAwayPoint(); // 1-1
  data.addAwayPoint(); // 1-2
  data.undoLastAction(); // 1-1
  data.undoLastAction(); // 1-0
  return data.getHomeScore() == 1 && data.getAwayScore() == 0;
}

(:test)
function undoWithNoHistoryDoesNotUnderflow(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.undoLastAction();
  return data.getHomeScore() == 0 && data.getAwayScore() == 0;
}

(:test)
function winNeedsTwoPointMargin(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(5);
  // Alternate up to 5-4 without ever passing through a win state.
  var toHome = [true, false, true, false, true, false, true, false, true];
  for (var i = 0; i < toHome.size(); i++) {
    if (toHome[i]) {
      data.addHomePoint();
    } else {
      data.addAwayPoint();
    }
  }
  if (data.getHomeScore() != 5 || data.getAwayScore() != 4) {
    return false;
  }
  if (data.checkWin()) {
    return false;
  } // 5-4 is not a win
  data.addHomePoint(); // 6-4
  return data.checkWin(); // now it is
}

(:test)
function pointsAreIgnoredAfterWin(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(2);
  data.addHomePoint();
  data.addHomePoint(); // 2-0 -> won
  data.addHomePoint(); // ignored
  data.addAwayPoint(); // ignored
  return data.getHomeScore() == 2 && data.getAwayScore() == 0;
}

(:test)
function mutatorsReportWhetherTheyChangedAnything(
  logger as Test.Logger
) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(2);
  if (!data.addHomePoint()) {
    return false;
  } // 1-0, scored
  if (!data.addHomePoint()) {
    return false;
  } // 2-0, scored -> won
  if (data.addHomePoint()) {
    return false;
  } // ignored after win
  if (data.addAwayPoint()) {
    return false;
  } // ignored after win
  if (!data.undoLastAction()) {
    return false;
  } // 1-0, undid a point
  if (!data.undoLastAction()) {
    return false;
  } // 0-0, undid a point
  if (data.undoLastAction()) {
    return false;
  } // history empty
  return true;
}

(:test)
function resetClearsScoreAndHistory(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.addHomePoint();
  data.addAwayPoint();
  data.reset();
  if (data.getHomeScore() != 0 || data.getAwayScore() != 0) {
    return false;
  }
  data.undoLastAction(); // history was cleared -> must not underflow
  return data.getHomeScore() == 0 && data.getAwayScore() == 0;
}

(:test)
function winAtIsConfigurable(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(11);
  return data.getWinAt() == 11;
}

(:test)
function freshDataHasDefaultSettings(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  return (
    data.getWinAt() == 7 &&
    data.getWinBy2() == true &&
    data.getCountDown() == false
  );
}

(:test)
function resetPreservesSettings(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(11);
  data.setWinBy2(false);
  data.addHomePoint();
  data.reset();
  return data.getWinAt() == 11 && data.getWinBy2() == false;
}

(:test)
function undoReopensScoringAfterWin(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(2);
  data.addHomePoint();
  data.addHomePoint(); // 2-0 -> won
  data.addHomePoint(); // ignored
  data.undoLastAction(); // 1-0, game no longer won
  if (data.checkWin()) {
    return false;
  }
  data.addHomePoint(); // 2-0 again
  return data.getHomeScore() == 2 && data.checkWin();
}

(:test)
function deucePlayContinuesBeyondWinScore(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(5); // win-by-2 on by default
  // 4-4, never passing through a win state.
  var toHome = [true, false, true, false, true, false, true, false];
  for (var i = 0; i < toHome.size(); i++) {
    if (toHome[i]) {
      data.addHomePoint();
    } else {
      data.addAwayPoint();
    }
  }
  if (data.getHomeScore() != 4 || data.getAwayScore() != 4) {
    return false;
  }
  data.addHomePoint(); // 5-4: reached winAt but no 2-point lead
  if (data.checkWin()) {
    return false;
  }
  data.addAwayPoint(); // 5-5: still going
  if (data.checkWin()) {
    return false;
  }
  data.addHomePoint(); // 6-5: still no margin
  if (data.checkWin()) {
    return false;
  }
  data.addHomePoint(); // 7-5: two clear
  return data.checkWin();
}

(:test)
function winScoreOffNeverWins(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(null);
  for (var i = 0; i < 40; i++) {
    data.addHomePoint();
  }
  return data.getHomeScore() == 40 && !data.checkWin();
}

(:test)
function winScoreTogglesOffAndBackOn(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(null);
  if (data.getWinAt() != null) {
    return false;
  }
  data.setWinAt(11);
  return data.getWinAt() == 11;
}

function clearPersisted() as Void {
  Storage.deleteValue(STORAGE_HOME);
  Storage.deleteValue(STORAGE_AWAY);
  Storage.deleteValue(STORAGE_ACTIONS);
  Storage.deleteValue(STORAGE_WIN_AT);
  Storage.deleteValue(STORAGE_WIN_BY_2);
}

// Alternate points home/away up to 5-4 without ever passing through a win state.
function playToFiveFour(data as SimpScoreData) as Void {
  var toHome = [true, false, true, false, true, false, true, false, true];
  for (var i = 0; i < toHome.size(); i++) {
    if (toHome[i]) {
      data.addHomePoint();
    } else {
      data.addAwayPoint();
    }
  }
}

(:test)
function firstToWinScoreWinsWhenWinByTwoOff(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(5);
  data.setWinBy2(false);
  playToFiveFour(data);
  return (
    data.getHomeScore() == 5 && data.getAwayScore() == 4 && data.checkWin()
  );
}

(:test)
function winByTwoOnStillNeedsMargin(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(5);
  data.setWinBy2(true);
  playToFiveFour(data);
  return (
    data.getHomeScore() == 5 && data.getAwayScore() == 4 && !data.checkWin()
  );
}

(:test)
function awaySideAlsoNeedsTwoPointMargin(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(5);
  // Mirror of winNeedsTwoPointMargin, with away leading instead of home.
  var toAway = [true, false, true, false, true, false, true, false, true];
  for (var i = 0; i < toAway.size(); i++) {
    if (toAway[i]) {
      data.addAwayPoint();
    } else {
      data.addHomePoint();
    }
  }
  if (data.getAwayScore() != 5 || data.getHomeScore() != 4) {
    return false;
  }
  if (data.checkWin()) {
    return false;
  } // 4-5 is not a win
  data.addAwayPoint(); // 4-6
  return data.checkWin(); // now it is
}

(:test)
function winByTwoToggleMidGameCanWinImmediately(
  logger as Test.Logger
) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(5);
  data.setWinBy2(true);
  playToFiveFour(data); // 5-4, no margin yet
  if (data.checkWin()) {
    return false;
  }
  data.setWinBy2(false); // rule relaxed mid-game -> 5-4 is now a win
  return data.checkWin();
}

(:test)
function winAtChangeMidGameReopensWonGame(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(2);
  data.addHomePoint();
  data.addHomePoint(); // 2-0 -> won
  if (!data.checkWin()) {
    return false;
  }
  data.setWinAt(5); // target raised -> game reopens
  return !data.checkWin();
}

(:test)
function winAtChangeMidGameCanInstantlyWin(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(10);
  for (var i = 0; i < 5; i++) {
    data.addHomePoint(); // 5-0
  }
  if (data.checkWin()) {
    return false;
  }
  data.setWinAt(5); // already past the lowered target, with margin
  return data.checkWin();
}

(:test)
function countDownStartsAtWinScore(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(20);
  data.setCountDown(true);
  data.reset(); // starting scores are only computed on (re)initialize
  return data.getHomeScore() == 20 && data.getAwayScore() == 20;
}

(:test)
function countDownPointsSubtract(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(20);
  data.setCountDown(true);
  data.reset();
  data.addHomePoint();
  data.addHomePoint();
  data.addAwayPoint();
  return data.getHomeScore() == 18 && data.getAwayScore() == 19;
}

(:test)
function countDownWinsTheInstantEitherSideHitsZero(
  logger as Test.Logger
) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(2);
  data.setCountDown(true);
  data.reset(); // 2-2
  data.addHomePoint(); // 1-2
  if (data.checkWin()) {
    return false;
  }
  data.addHomePoint(); // 0-2
  return data.checkWin();
}

// The core reason this mode exists: win by 2 has no meaning when each side
// falls toward its own zero independently, so it must never affect checkWin()
// here. Same scenario as countDownWinsTheInstantEitherSideHitsZero, with
// winBy2 explicitly off, reaching the identical result.
(:test)
function countDownIgnoresWinByTwo(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(2);
  data.setWinBy2(false);
  data.setCountDown(true);
  data.reset(); // 2-2
  data.addHomePoint(); // 1-2
  if (data.checkWin()) {
    return false;
  }
  data.addHomePoint(); // 0-2
  return data.checkWin();
}

(:test)
function countDownPointsIgnoredAfterWinAndScoreNeverNegative(
  logger as Test.Logger
) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(1);
  data.setCountDown(true);
  data.reset(); // 1-1
  data.addHomePoint(); // 0-1 -> won
  data.addHomePoint(); // ignored
  return data.getHomeScore() == 0 && data.getAwayScore() == 1;
}

(:test)
function countDownUndoAddsPointBack(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(20);
  data.setCountDown(true);
  data.reset();
  data.addHomePoint(); // 19-20
  data.undoLastAction(); // 20-20
  return data.getHomeScore() == 20 && data.getAwayScore() == 20;
}

(:test)
function countDownWithWinScoreOffNeverWins(logger as Test.Logger) as Boolean {
  var data = new SimpScoreData();
  data.setWinAt(null);
  data.setCountDown(true);
  data.reset(); // starts at 0, no floor
  for (var i = 0; i < 40; i++) {
    data.addHomePoint();
  }
  return data.getHomeScore() == -40 && !data.checkWin();
}

(:test)
function persistRoundTripsCountDown(logger as Test.Logger) as Boolean {
  clearPersisted();
  var a = new SimpScoreData();
  a.setCountDown(true);
  a.persist();

  var b = new SimpScoreData();
  b.restore();
  var ok = b.getCountDown() == true;

  clearPersisted();
  return ok;
}

(:test)
function persistRoundTripsWinByTwo(logger as Test.Logger) as Boolean {
  clearPersisted();
  var a = new SimpScoreData();
  a.setWinBy2(false);
  a.persist();

  var b = new SimpScoreData();
  b.restore();
  var ok = b.getWinBy2() == false;

  clearPersisted();
  return ok;
}

(:test)
function persistRestoresScoreHistoryAndWinScore(
  logger as Test.Logger
) as Boolean {
  clearPersisted();
  var a = new SimpScoreData();
  a.setWinAt(15);
  a.addHomePoint();
  a.addHomePoint();
  a.addAwayPoint();
  a.persist();

  var b = new SimpScoreData();
  b.restore();
  var ok = b.getHomeScore() == 2 && b.getAwayScore() == 1 && b.getWinAt() == 15;
  b.undoLastAction(); // restored history: drops the last (away) point
  ok = ok && b.getHomeScore() == 2 && b.getAwayScore() == 0;

  clearPersisted();
  return ok;
}

(:test)
function restoreOnEmptyStorageKeepsDefaults(logger as Test.Logger) as Boolean {
  clearPersisted();
  var data = new SimpScoreData();
  data.restore();
  var ok =
    data.getHomeScore() == 0 &&
    data.getAwayScore() == 0 &&
    data.getWinAt() == 7 &&
    data.getWinBy2() == true;
  data.undoLastAction(); // no restored history -> must not underflow
  return ok && data.getHomeScore() == 0;
}

(:test)
function winScoreValueComposesTensAndOnes(logger as Test.Logger) as Boolean {
  return winScoreValue(2, 1) == 21 && winScoreValue(0, 7) == 7;
}

(:test)
function winScoreValueZeroMeansOff(logger as Test.Logger) as Boolean {
  return winScoreValue(0, 0) == null;
}

(:test)
function wrapDigitWrapsAtBothEnds(logger as Test.Logger) as Boolean {
  return wrapDigit(9, 1) == 0 && wrapDigit(0, -1) == 9;
}

(:test)
function persistRoundTripsWinScoreOff(logger as Test.Logger) as Boolean {
  clearPersisted();
  var a = new SimpScoreData();
  a.setWinAt(null);
  a.persist();

  var b = new SimpScoreData();
  b.restore();
  var ok = b.getWinAt() == null;

  clearPersisted();
  return ok;
}
