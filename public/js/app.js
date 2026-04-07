// Highlight active nav link
document.querySelectorAll('.nav-link').forEach(link => {
  const path = window.location.pathname.split('/')[1];
  const href = link.getAttribute('href').replace('/', '');
  if ((path === '' && href === '') || (path && href && path === href)) {
    link.classList.add('active');
  }
});
