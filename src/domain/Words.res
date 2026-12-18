// The words to learn, by language and by level: 2 letters, 3 letters, 4
// letters, long words, short phrases. A word has letters of the alphabet
// only: "a demain" has no accent.

type language = Fr | En | De

let languages = [(Fr, `français`), (En, "English"), (De, "Deutsch")]

let names = ["2 letters", "3 letters", "4 letters", "long words", "short phrases"]

let fr = [
  ["le", "la", "tu", "je", "et", "un", "il", "on"],
  ["oui", "non", "toi", "moi", "ami", "mer", "bon", "vie"],
  ["aime", "vous", "nous", "bleu", "chat", "lune", "jour", "main"],
  ["bonjour", "merci", "maison", "musique", "soleil", "demain"],
  ["je t aime", "tu me dis oui", "a demain", "il est la", "on y va", "le chat dort"],
]

let en = [
  ["me", "we", "it", "is", "to", "go", "no", "he"],
  ["yes", "you", "the", "cat", "sun", "sea", "day", "and"],
  ["love", "good", "moon", "blue", "time", "song", "hand", "home"],
  ["hello", "thanks", "music", "friend", "morning", "house"],
  ["i love you", "see you soon", "how are you", "good night", "it is me", "we are here"],
]

let de = [
  ["du", "ja", "es", "so", "wo", "im", "er", "zu"],
  ["ich", "und", "gut", "tag", "nie", "mit", "rot", "wir"],
  ["gern", "blau", "mond", "haus", "hand", "lied", "zeit", "nein"],
  ["hallo", "danke", "morgen", "freund", "musik", "sonne"],
  ["ich liebe dich", "guten tag", "bis morgen", "wie geht es", "es ist gut", "wir sind da"],
]

let levels = language =>
  switch language {
  | Fr => fr
  | En => en
  | De => de
  }
