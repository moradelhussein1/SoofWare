
const moodMessages = {

    HAPPY: {
        title: "السيستم زي الفل",
        dialogue: "كله في السليم يا معلم، هات شاي بقى.",
        color: "#34D399"
    },

    TIRED: {
        title: "أنا اتهريت",
        dialogue: "ارحم المعالج يا بني، هو أنا شغال عندك؟",
        color: "#FBBF24"
    },

    HUNGRY: {
        title: "جعان يا جدعان",
        dialogue: "الهارد اتملى، مش لاقي حتة أحط فيها برسيم.",
        color: "#FBBF24"
    },

    FEVERISH: {
        title: "أنا بولع",
        dialogue: "أنا خروف مش سيخ شاورما!",
        color: "#F87171"
    },

    SCARED: {
        title: "فيه حاجة مريبة",
        dialogue: "مين اللي بيلف حوالين السيستم؟",
        color: "#F87171"
    },

    WORRIED: {
        title: "قلبي مش مطمن",
        dialogue: "حاسس إن فيه مصيبة جاية في السكة.",
        color: "#FBBF24"
    },

    SLEEPING: {
        title: "سيبوني أنام",
        dialogue: "محدش يصحيني إلا لو السيستم ولع.",
        color: "#A1A1AA"
    }

};

const moodPriority = [
    "SCARED",
    "FEVERISH",
    "HUNGRY",
    "TIRED",
    "WORRIED",
    "SLEEPING",
    "HAPPY"
];

const alertMessages = {
    CPU_HIGH: "يا عم ارحم المعالج، ده مش موتور توك توك!",
    RAM_HIGH: "إنت فاتح كل ده ليه يا بني؟",
    DISK_LOW: "زقوا يا جدعان، مفيش مكان!",
    TEMPERATURE_HIGH: "حد يجيبلي مروحة!",
    ZOMBIE_DETECTED: "اللي خلص شغل يتفضل يمشي!",
    NETWORK_HIGH: "إنت بتنزل الإنترنت كله ولا إيه؟",
    SWAP_HIGH: "خلصنا اللي معانا وبدأنا نستلف.",
    CPU_RECOVERED: "أخيراً خدت نفسي، ربنا يهديك.",
    SYSTEM_RECOVERED: "كانت غمة وربنا شالها.",
    TEMPERATURE_UNAVAILABLE: "الترمومتر ضاع يا جدعان.",
    COLLECTOR_STOPPED: "هو أنا اتنسيت ولا إيه؟",
    SYSTEM_STARTED: "صباح الفل يا رجالة، فتحنا المحل."
};

const greetings = {
    morning: "صباح الفل يا رجالة.",
    afternoon: "الدنيا ماشية معاكم؟",
    evening: "مساء البرسيم على الحبايب.",
    night: "تصبحوا على خير يا جدعان."
};
