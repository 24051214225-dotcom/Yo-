function parsePositiveInteger(value) {
  if (typeof value !== 'string' && typeof value !== 'number') {
    return null;
  }

  const parsed = Number(value);
  return Number.isSafeInteger(parsed) && parsed > 0 ? parsed : null;
}

function isValidDate(value) {
  if (typeof value !== 'string' || !/^[1-9]\d{3}-\d{2}-\d{2}$/.test(value)) {
    return false;
  }

  const date = new Date(`${value}T00:00:00.000Z`);
  return !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === value;
}

function parseWholeHourTime(value) {
  if (typeof value !== 'string') {
    return null;
  }

  const match = /^(?:([01]\d|2[0-3]):00(?::00)?)$/.exec(value);
  if (!match) {
    return null;
  }

  const hour = Number(match[1]);
  return {
    hour,
    minutes: hour * 60,
    value: `${match[1]}:00:00`
  };
}

function timeToMinutes(value) {
  if (typeof value !== 'string') {
    return null;
  }

  const match = /^(\d{2}):(\d{2}):(\d{2})$/.exec(value);
  if (!match) {
    return null;
  }

  return Number(match[1]) * 60 + Number(match[2]) + Number(match[3]) / 60;
}

function formatTime(minutes) {
  const hour = String(Math.floor(minutes / 60)).padStart(2, '0');
  const minute = String(minutes % 60).padStart(2, '0');
  return `${hour}:${minute}:00`;
}

module.exports = {
  formatTime,
  isValidDate,
  parsePositiveInteger,
  parseWholeHourTime,
  timeToMinutes
};
