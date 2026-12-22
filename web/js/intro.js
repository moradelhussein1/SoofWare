(function () {

    const sessionKey = "soofware-intro-seen";

    /* Create Welcome Dialog */

    const intro = document.createElement("dialog");

    intro.id = "welcome-intro";

    intro.setAttribute(
        "aria-labelledby", "welcome-title"
    );

    intro.innerHTML = `

        <div class="intro-content">

            <h1 class="intro-logo">SoofWare</h1>

            <div class="intro-character"></div>

            <div class="intro-bubble">

                <h2 id="welcome-title">
                    السلام عليكم
                </h2>

                <p>
                    أنا رامبو، خروفك الشخصي اللي هيراقب الجهاز ويقولك الدنيا ماشية إزاي!
                </p>

            </div>

            <button id="skip-intro" type="button">
                Skip
            </button>

        </div>

    `;

    document.body.appendChild(intro);


    /* Copy Original RAMbo */

    const original = document.querySelector(".sheep svg");

    if (!original) {
        return;
    }

    const sheep = original.cloneNode(true);

    const expression = sheep.querySelector("#expression");

    expression.innerHTML = `

        <g class="intro-neutral">
            <path d="M57 81 L69 81"/>
            <path d="M91 81 L103 81"/>
            <path d="M73 103 L87 103"/>
        </g>

        <g class="intro-smile">
            <path d="M57 83 Q63 70 69 83"/>
            <path d="M91 83 Q97 70 103 83"/>
            <path d="M70 99 Q80 114 90 99"/>
        </g>

    `;

    expression.setAttribute("stroke", "#34D399");

    /* Avoid Duplicate Dashboard IDs */

    sheep.querySelectorAll("[id]").forEach(element => {

        element.removeAttribute("id");

    });

    sheep.removeAttribute("id");


    /* Create Waving Hoof */

    const wave = document.createElementNS(
        "http://www.w3.org/2000/svg",
        "g"
    );

    wave.setAttribute("class", "intro-wave");

    wave.innerHTML = `

        <path d="M130 112 Q148 110 151 90"
              stroke="#756E60"
              stroke-width="10"
              stroke-linecap="round"
              fill="none"/>

        <ellipse cx="152" cy="88"
                 rx="8" ry="10"
                 fill="#303A34"/>

    `;

    sheep.appendChild(wave);

    sheep.setAttribute(
        "viewBox", "-10 0 180 155"
    );

    intro.querySelector(".intro-character")
        .appendChild(sheep);


    /* Replay Introduction Button */

    const replayButton = document.createElement("button");

    replayButton.id = "replay-intro";

    replayButton.type = "button";

    replayButton.textContent = "Replay Introduction";

    document.getElementById("theme-toggle")
        .insertAdjacentElement("afterend", replayButton);


    /* Introduction Timer */

    let introTimer = null;

    let fadeTimer = null;


    function closeIntro(immediate = false) {

        clearTimeout(introTimer);

        clearTimeout(fadeTimer);

        if (!intro.open) {
            return;
        }

        if (immediate) {

            intro.close();

            intro.classList.remove("intro-closing");

            return;

        }

        intro.classList.add("intro-closing");

        fadeTimer = setTimeout(function () {

            intro.close();

            intro.classList.remove("intro-closing");

        }, 300);

    }


    /* Play Introduction */

    function playIntro() {

        if (intro.open) {
            return;
        }

        intro.classList.remove("intro-closing");

        intro.showModal();

        try {

            sessionStorage.setItem(sessionKey, "true");

        } catch (error) {

            console.warn("Session preference unavailable");

        }

        introTimer = setTimeout(closeIntro, 4500);

    }


    /* Interactive Buttons */

    document.getElementById("skip-intro")
        .addEventListener("click", function () {

            closeIntro(true);

        });

    replayButton.addEventListener("click", playIntro);

    intro.addEventListener("cancel", function (event) {

        event.preventDefault();

        closeIntro(true);

    });


    /* Play Once Per Browser Session */

    let alreadyPlayed = false;

    try {

        alreadyPlayed =
            sessionStorage.getItem(sessionKey) === "true";

    } catch (error) {

        console.warn("Session preference unavailable");

    }

    if (!alreadyPlayed) {

        playIntro();

    }

})();