enum EnglishSpelling {
    // Common chat and technical spellings that can contain Telex or VNI keys.
    // Short overlaps such as "as", "if", "is", and "us" leave Vietnamese precedence.
    private static let words = Set("""
        access account action active add address admin after afternoon again agent allow
        already always answer anyone anything apple apply archive around assistant audio
        available awesome back backup batch before better binary branch browser build button
        cache call cancel case change check chrome clean click close cloud code codec
        color comment commit config connect console contact content continue copy correct
        create current dashboard data database debug default delete deploy desktop detail
        device dialog diff directory discord display docker document done download draft
        edit email empty enabled editor error example excel expect expected export extension false feature
        feedback field file files filter final finish firefox fix folder font format forward
        framework function game gate general github gitlab good great group guide handle
        happy hello help history home image import input install issue item javascript
        join json keyboard label language laptop later layer learn leave library license
        link list live local localhost lock login logout macbook macos markdown meeting
        memory menu merge message messages method model module monday mouse movie music
        name native network new next node note notice number object office offices okay open
        option order output package page panel password paste path pause photo picture
        play plugin point preview private process profile project prompt public push python
        query quick react read ready record refresh remove reply report request reset result
        retry review right room route rules run safari save screen script search section
        select send server servers service session settings share shell shift shortcut show
        size slack sort source space speak start state status stop storage stream string
        support swift sync system table target task team terminal test tested testing tests
        text theme thread time title today toggle tomorrow tool topic touch translate tree
        true type undo update upload user users value verify version video view voice vscode
        wait web website welcome window windows work workspace write wrong xcode yellow
        yesterday zoom
        """.split(whereSeparator: \.isWhitespace).map(String.init))

    static func recognizes(_ spelling: String) -> Bool {
        words.contains(spelling.lowercased())
    }
}
