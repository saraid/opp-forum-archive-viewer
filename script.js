window.addEventListener('load', () => {
  const dateTimeFormatter = new Intl.DateTimeFormat(undefined, {
    dateStyle: 'medium',
    timeStyle: 'short',
  });

  document.querySelectorAll('time[datetime]').forEach((elem) => {
    const isoString = elem.getAttribute('datetime');
    const date = new Date(isoString);

    if (!Number.isNaN(date.getTime())) {
      elem.textContent = dateTimeFormatter.format(date);
    }
  });

  document.querySelector('#signature-toggle').addEventListener('click', (evt) => {
    const visible = evt.target.checked;
    document.querySelectorAll('.post-signature').forEach((elem) => {
      elem.style.display = visible ? 'block' : 'none';
    });
  });
});
