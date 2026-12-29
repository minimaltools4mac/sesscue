import JavaScriptCore
import Testing
@testable import Naht

@Test func textUebersteht() {
    let s = "Ä \"Zitat\" \\ </script>\n\u{2028}\u{2029} 😀", js = jsText(s)
    #expect(!js.contains("\u{2028}") && !js.contains("\u{2029}"))
    #expect(JSContext()!.evaluateScript(js).toString() == s)
}

/// Hülle in einem nachgebauten Fenster: Rückweg, Hinweis nach 15 Sekunden ohne Puls, Schwarz, keine zwei Uhren.
@Test func huelle() {
    let c = JSContext()!
    c.evaluateScript("""
    var window=this,uhren={},nr=0,zeilen=[],kinder=[];
    var console={log:function(t){zeilen.push(t);}};
    function element(){return {style:{},appendChild:function(k){}};}
    var document={createElement:element,documentElement:{appendChild:function(k){kinder.push(k);}}};
    function setInterval(f){uhren[++nr]=f;return nr;} function clearInterval(n){delete uhren[n];} var setTimeout=setInterval,clearTimeout=clearInterval;
    var lauscher={},ms=0; function addEventListener(a,f){(lauscher[a]=lauscher[a]||[]).push(f);} function Date(){this.getTime=function(){return ms;};}
    function melde(a,e){for(var i=0;i<(lauscher[a]||[]).length;i++)lauscher[a][i](e);}
    function wisch(dx,dy,dauer,finger){
      var t=[{clientX:400,clientY:400}];if(finger)t.push(t[0]);melde('touchstart',{touches:t});
      ms+=dauer;melde('touchend',{touches:[],changedTouches:[{clientX:400+dx,clientY:400+dy}]});var z=zeilen;zeilen=[];return z.join();}
    function tick(n){for(var i=0;i<n;i++)for(var k in uhren)uhren[k]();}
    """)
    func wert(_ js: String) -> String { c.evaluateScript(js)?.toString() ?? "" }
    c.evaluateScript(Huelle.skript); c.evaluateScript("setInterval(function(){zeilen.push('alte Seite');},3000)"); c.evaluateScript(Huelle.skript)
    #expect(c.exception == nil)
    #expect(wert("Object.keys(uhren).length") == "1")
    c.evaluateScript("webkit.messageHandlers.connector.postMessage({art:'tipp',id:'a'})")
    #expect(wert("zeilen[0]") == Huelle.vorsatz + #"{"art":"tipp","id":"a"}"#)
    c.evaluateScript("tick(14)"); #expect(wert("kinder[2].style.display") != "block")
    c.evaluateScript("tick(1)"); #expect(wert("kinder[2].style.display") == "block")
    c.evaluateScript(Huelle.puls(dunkel: true))
    #expect(wert("kinder[2].style.display+' '+kinder[3].style.display") == "none block")
    #expect(wert("zeilen=[];wisch(-200,0,200)") == "")                 // schwarz: Wer das Glas abwischt, schaltet nicht um
    c.evaluateScript(Huelle.puls(dunkel: false)); #expect(wert("kinder[3].style.display") == "none")

    // Wischen; die Hülle von vorhin hört noch mit, darf aber nicht doppelt melden
    #expect(wert("wisch(-200,30,200)") == Huelle.vorsatz + #"{"connector":"next"}"#)
    #expect(wert("wisch(90,-20,700)") == Huelle.vorsatz + #"{"connector":"previous"}"#)
    for kein in ["wisch(0,300,200)", "wisch(-200,150,200)", "wisch(-60,0,200)", "wisch(-200,0,900)", "wisch(-200,0,200,true)"] { #expect(wert(kein) == "", "\(kein)") }
}
