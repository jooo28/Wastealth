/// Pure, deterministic matching: the score is relevance, not a probability.
class SmartMatch {
  static const aliases = <String,String>{
    'ক্যালকুলেটর':'calculator','ক্যালকুলেটার':'calculator','বই':'book',
    'বুক':'book','books':'book','ছাতা':'umbrella','চার্জার':'charger',
    'ব্যাগ':'bag','হেডফোন':'headphone','headphones':'headphone',
    'কলম':'pen','খাতা':'notebook','ল্যাপটপ':'laptop','পাওয়ার':'power',
    'পাওয়ার':'power','ব্যাটারি':'battery','কিট':'kit','সায়েন্টিফিক':'scientific',
  };
  static Set<String> tokens(String text) => text.toLowerCase()
      .replaceAllMapped(RegExp('[০-৯]'),(m)=>'০১২৩৪৫৬৭৮৯'.indexOf(m[0]!).toString())
      .split(RegExp(r'[^a-z0-9\u0980-\u09ff]+'))
      .where((s)=>s.isNotEmpty).map((s)=>aliases[s]??s).toSet();
  static int score(String need,String title,String description) {
    final n=tokens(need), t=tokens(title), d=tokens(description);
    if(n.isEmpty)return 0;
    final count=n.where(t.contains).length;
    final extra=n.where((s)=>!t.contains(s)&&d.contains(s)).length;
    return ((100*count+55*extra)/n.length).round();
  }
  static bool matches(Map<String,dynamic> need, {required String source, required String matchMode, required double price, required String title, required String description}) {
    final mode=need['mode'], budget=need['budget'];
    if(need['query'] is! String||!price.isFinite||price<0||!['any','buy','borrow','free','swap','lost','found'].contains(mode)||budget is! num||!budget.isFinite||budget<0)return false;
    final special=['swap','lost','found'].contains(mode);
    if(special?(matchMode!=mode||budget!=0):matchMode!='market')return false;
    if(!special&&(mode=='buy'&&source!='listings'||mode=='borrow'&&source!='lending_items'||mode=='free'&&price!=0||price>budget))return false;
    return score('${need['query']}',title,description)>=70;
  }
  static double? unitPrice(Map<String,dynamic> d) {
    final p=d['price']; if(p is! num||!p.isFinite||p<0)return null;
    if(d['priceType']=='unit')return p.toDouble();
    final q=d['initialQuantity']??d['quantity'];
    return q is num&&q.isFinite&&q>0?p/q:null;
  }
}
