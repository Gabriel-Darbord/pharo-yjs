"
I write many texts as one long text and a column of their sizes, counted in UTF-16 code units. I am `StringEncoder` of lib0.
"
Class {
	#name : 'YTextColumnWriter',
	#superclass : 'Object',
	#instVars : [
		'texts',
		'sizes'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'accessing' }
YTextColumnWriter >> contents [

	^ YWriter streamContents: [ :writer |
			  writer
				  writeString: texts contents;
				  writeAll: sizes contents ]
]

{ #category : 'initialization' }
YTextColumnWriter >> initialize [

	super initialize.
	texts := WriteStream on: String new.
	sizes := YUintRunWriter new
]

{ #category : 'writing' }
YTextColumnWriter >> nextPut: units [

	texts nextPutAll: units.
	sizes nextPut: units size
]
