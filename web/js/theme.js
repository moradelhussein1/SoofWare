
/* Dark and Light Mode */

const themeButton =
    document.getElementById("theme-toggle");


function applyTheme(theme) {

    if (theme === "light") {

        document.body.classList.add("light-mode");

        themeButton.textContent = "🌙 Dark Mode";

    } else {

        document.body.classList.remove("light-mode");

        themeButton.textContent = "☀️ Light Mode";

    }

    localStorage.setItem("soofware-theme", theme);

}


/* Change Theme */

themeButton.addEventListener("click", function() {

    const lightMode =
        document.body.classList.contains("light-mode");

    if (lightMode) {

        applyTheme("dark");

    } else {

        applyTheme("light");

    }

});


/* Restore Saved Theme */

const savedTheme =
    localStorage.getItem("soofware-theme") || "dark";

applyTheme(savedTheme);
