enum VoiceCommand {
  next,
  previous,
  repeat,
  startTimer,
  ingredients,
  finish,
  stopListening,
  pause,
  unknown,
}

class VoiceCommandParser {
  VoiceCommand parse(String transcript) {
    final text = transcript
        .toLowerCase()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .trim();
    if (text.isEmpty) return VoiceCommand.unknown;
    if (_hasAny(text, [
      'stop listening',
      'stop voice',
      'stop hands free',
      "arrête d'écouter",
      "arrete d'ecouter",
      "arrêter d'écouter",
      'arrêter l’écoute',
      'أوقف الاستماع',
      'اوقف الاستماع',
      'توقف عن الاستماع',
      'إيقاف الاستماع',
    ])) {
      return VoiceCommand.stopListening;
    }
    if (_hasAny(text, [
      'pause',
      'stop timer',
      'arrête le minuteur',
      'arrete le minuteur',
      'arrêter le minuteur',
      'met le minuteur en pause',
      'أوقف المؤقت',
      'اوقف المؤقت',
      'إيقاف المؤقت',
      'إيقاف',
    ])) {
      return VoiceCommand.pause;
    }
    if (_hasAny(text, [
      'next step',
      'next',
      'forward',
      'continue',
      'étape suivante',
      'etape suivante',
      'suivant',
      'avance',
      'continuer',
      'الخطوة التالية',
      'التالي',
      'تابع',
      'استمر',
    ])) {
      return VoiceCommand.next;
    }
    if (_hasAny(text, [
      'go back',
      'back',
      'previous',
      'last step',
      'étape précédente',
      'etape precedente',
      'précédent',
      'precedent',
      'retour',
      'en arrière',
      'en arriere',
      'الخطوة السابقة',
      'السابق',
      'رجوع',
      'ارجع',
    ])) {
      return VoiceCommand.previous;
    }
    if (_hasAny(text, [
      'repeat',
      'again',
      'read that',
      'read the step',
      'répète',
      'repete',
      'répéter',
      'repeter',
      'encore',
      'relis',
      'كرر',
      'أعد',
      'اعد',
      'اقرأ مرة أخرى',
      'اقرا مرة اخرى',
    ])) {
      return VoiceCommand.repeat;
    }
    if (_hasAny(text, [
      'start timer',
      'start a timer',
      'set timer',
      'set a timer',
      'timer',
      'minuteur',
      'chronomètre',
      'chronometre',
      'démarre le minuteur',
      'demarre le minuteur',
      'lance le minuteur',
      'مؤقت',
      'ابدأ المؤقت',
      'ابدأ مؤقت',
      'شغل المؤقت',
    ])) {
      return VoiceCommand.startTimer;
    }
    if (_hasAny(text, [
      'ingredients',
      'show ingredients',
      'ingrédients',
      'ingredients',
      'montre les ingrédients',
      'montre les ingredients',
      'affiche les ingrédients',
      'affiche les ingredients',
      'المكونات',
      'اعرض المكونات',
      'أظهر المكونات',
      'اظهر المكونات',
    ])) {
      return VoiceCommand.ingredients;
    }
    if (_hasAny(text, [
      'finish cooking',
      'finish',
      'done cooking',
      'done',
      'termine',
      'terminer',
      'fini',
      "j'ai fini",
      'إنهاء',
      'انهاء',
      'انتهيت',
      'أنهيت',
      'انتهى الطبخ',
    ])) {
      return VoiceCommand.finish;
    }
    return VoiceCommand.unknown;
  }

  bool _hasAny(String text, List<String> phrases) {
    for (final phrase in phrases) {
      if (text == phrase || text.contains(phrase)) return true;
    }
    return false;
  }
}
