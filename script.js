const siteHeader = document.querySelector('.site-header');
const navToggle = document.getElementById('navToggle');
const siteNav = document.getElementById('siteNav');
const backToTop = document.getElementById('backToTop');
const progressBar = document.querySelector('.progress-bar');
const openInvitation = document.getElementById('openInvitation');
const loadingScreen = document.getElementById('loadingScreen');
const musicButton = document.getElementById('musicToggle');
const backgroundAudio = document.getElementById('backgroundAudio');
const lightbox = document.getElementById('lightbox');
const lightboxImage = document.getElementById('lightboxImage');
const lightboxClose = document.getElementById('lightboxClose');
const galleryItems = document.querySelectorAll('.gallery-item');
const form = document.getElementById('rsvpForm');

const countdownElements = {
  days: document.getElementById('days'),
  hours: document.getElementById('hours'),
  minutes: document.getElementById('minutes'),
  seconds: document.getElementById('seconds'),
};

const celebrationDate = new Date('December 20, 2026 09:00:00');

window.addEventListener('load', () => {
  window.setTimeout(() => {
    loadingScreen.classList.add('hidden');
  }, 1400);
  updateCountdown();
  setInterval(updateCountdown, 1000);
});

window.addEventListener('scroll', () => {
  const scrollAmount = window.scrollY;
  const pageHeight = document.documentElement.scrollHeight - window.innerHeight;
  const scrollProgress = pageHeight > 0 ? (scrollAmount / pageHeight) * 100 : 0;
  progressBar.style.width = `${scrollProgress}%`;

  backToTop.style.display = scrollAmount > 500 ? 'grid' : 'none';
});

navToggle.addEventListener('click', () => {
  const expanded = navToggle.getAttribute('aria-expanded') === 'true';
  navToggle.setAttribute('aria-expanded', String(!expanded));
  siteNav.classList.toggle('open');
});

document.querySelectorAll('.site-nav a').forEach((link) => {
  link.addEventListener('click', () => {
    siteNav.classList.remove('open');
    navToggle.setAttribute('aria-expanded', 'false');
  });
});

openInvitation.addEventListener('click', () => {
  document.getElementById('hero').scrollIntoView({ behavior: 'smooth' });
});

backToTop.addEventListener('click', () => {
  window.scrollTo({ top: 0, behavior: 'smooth' });
});

musicButton.addEventListener('click', () => {
  if (backgroundAudio.paused) {
    backgroundAudio.play().catch(() => null);
    musicButton.classList.add('playing');
  } else {
    backgroundAudio.pause();
    musicButton.classList.remove('playing');
  }
});

backgroundAudio.addEventListener('play', () => {
  musicButton.classList.add('playing');
});

backgroundAudio.addEventListener('pause', () => {
  musicButton.classList.remove('playing');
});

const updateCountdown = () => {
  const now = new Date();
  const distance = celebrationDate - now;

  if (distance < 0) {
    countdownElements.days.textContent = '00';
    countdownElements.hours.textContent = '00';
    countdownElements.minutes.textContent = '00';
    countdownElements.seconds.textContent = '00';
    return;
  }

  const days = Math.floor(distance / (1000 * 60 * 60 * 24));
  const hours = Math.floor((distance / (1000 * 60 * 60)) % 24);
  const minutes = Math.floor((distance / (1000 * 60)) % 60);
  const seconds = Math.floor((distance / 1000) % 60);

  countdownElements.days.textContent = String(days).padStart(2, '0');
  countdownElements.hours.textContent = String(hours).padStart(2, '0');
  countdownElements.minutes.textContent = String(minutes).padStart(2, '0');
  countdownElements.seconds.textContent = String(seconds).padStart(2, '0');
};

galleryItems.forEach((item) => {
  item.addEventListener('click', () => {
    const imageSrc = item.dataset.image;
    lightboxImage.src = imageSrc;
    lightbox.classList.add('active');
    lightbox.setAttribute('aria-hidden', 'false');
  });
});

lightboxClose.addEventListener('click', closeLightbox);
lightbox.addEventListener('click', (event) => {
  if (event.target === lightbox || event.target === lightboxClose) {
    closeLightbox();
  }
});

window.addEventListener('keydown', (event) => {
  if (event.key === 'Escape' && lightbox.classList.contains('active')) {
    closeLightbox();
  }
});

function closeLightbox() {
  lightbox.classList.remove('active');
  lightbox.setAttribute('aria-hidden', 'true');
  lightboxImage.src = '';
}

const sectionLinks = document.querySelectorAll('.site-nav a');
const sections = Array.from(sectionLinks).map((link) => document.querySelector(link.getAttribute('href')));

const observer = new IntersectionObserver(
  (entries) => {
    entries.forEach((entry) => {
      const index = sections.indexOf(entry.target);
      if (index !== -1) {
        sectionLinks[index].classList.toggle('active', entry.isIntersecting);
      }
    });
  },
  { threshold: 0.45 }
);

sections.forEach((section) => {
  if (section) observer.observe(section);
});

form.addEventListener('submit', (event) => {
  event.preventDefault();
  const nameInput = document.getElementById('guestName');
  const phoneInput = document.getElementById('phoneNumber');
  const attendanceSelect = document.getElementById('attendance');
  const guestCountInput = document.getElementById('guestCount');
  const messageInput = document.getElementById('message');

  const nameError = document.getElementById('nameError');
  const phoneError = document.getElementById('phoneError');
  const attendanceError = document.getElementById('attendanceError');
  const guestCountError = document.getElementById('guestCountError');
  const messageError = document.getElementById('messageError');
  const status = document.getElementById('formStatus');

  let hasError = false;

  nameError.style.display = 'none';
  phoneError.style.display = 'none';
  attendanceError.style.display = 'none';
  guestCountError.style.display = 'none';
  messageError.style.display = 'none';
  status.textContent = '';

  if (!nameInput.value.trim()) {
    nameError.style.display = 'block';
    hasError = true;
  }

  if (!/^[0-9+\s()-]{8,20}$/.test(phoneInput.value.trim())) {
    phoneError.style.display = 'block';
    hasError = true;
  }

  if (!attendanceSelect.value) {
    attendanceError.style.display = 'block';
    hasError = true;
  }

  if (!guestCountInput.value || Number(guestCountInput.value) < 1) {
    guestCountError.style.display = 'block';
    hasError = true;
  }

  if (!messageInput.value.trim()) {
    messageError.style.display = 'block';
    hasError = true;
  }

  if (!hasError) {
    status.textContent = 'Thank you! Your RSVP has been recorded.';
    form.reset();
  }
});
