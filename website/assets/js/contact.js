/* Captain Cooks — contact form.
 *
 * This form is a front-end demonstration. It validates in the browser and then
 * shows a success panel. IT SENDS NOTHING — there is no fetch, no XHR, no
 * form action, no third-party endpoint anywhere in this file, which is what
 * lets the privacy policy state that this site makes no outbound requests.
 *
 * To make it really send: replace the body of deliver() with a request to your
 * endpoint, returning a promise that resolves on success and rejects on
 * failure. Nothing else in this file needs to change. Remember to update
 * /privacy-policy (section 6) and the notice on the contact page when you do.
 */

(function () {
  "use strict";

  var form = document.getElementById("contact-form");
  if (!form) return;

  var panel = document.getElementById("contact-panel");
  var sent = document.getElementById("contact-sent");
  var button = document.getElementById("contact-submit");

  var EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

  function fieldOf(input) {
    return input.closest(".field");
  }

  function setError(input, message) {
    var field = fieldOf(input);
    if (!field) return;
    var slot = field.querySelector(".error");
    if (slot) slot.textContent = message;
    field.classList.toggle("is-invalid", Boolean(message));
    input.setAttribute("aria-invalid", message ? "true" : "false");
  }

  function validate(input) {
    var value = (input.value || "").trim();

    if (!value) {
      setError(input, input.dataset.missing || "This one is required.");
      return false;
    }
    if (input.type === "email" && !EMAIL.test(value)) {
      setError(input, "That does not look like an email address.");
      return false;
    }
    if (input.name === "message" && value.length < 10) {
      setError(input, "Please give us a little more to go on.");
      return false;
    }

    setError(input, "");
    return true;
  }

  var inputs = Array.prototype.slice.call(
    form.querySelectorAll("input[required], select[required], textarea[required]")
  );

  inputs.forEach(function (input) {
    // Only nag after the field has been left once, never mid-typing.
    input.addEventListener("blur", function () {
      validate(input);
    });
    input.addEventListener("input", function () {
      if (fieldOf(input) && fieldOf(input).classList.contains("is-invalid")) validate(input);
    });
  });

  function deliver() {
    // Simulated only. See the note at the top of this file.
    return new Promise(function (resolve) {
      setTimeout(resolve, 700);
    });
  }

  form.addEventListener("submit", function (event) {
    event.preventDefault();

    var invalid = inputs.filter(function (input) {
      return !validate(input);
    });

    if (invalid.length) {
      invalid[0].focus();
      return;
    }

    button.disabled = true;
    button.textContent = "Sending…";

    deliver().then(function () {
      var name = (form.elements.name.value || "").trim().split(/\s+/)[0];
      var greeting = document.getElementById("sent-greeting");
      if (greeting && name) {
        greeting.textContent = "Thank you, " + name + ".";
      }

      panel.hidden = true;
      sent.hidden = false;
      sent.focus();
    });
  });
})();
