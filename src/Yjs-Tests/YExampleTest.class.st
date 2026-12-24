"
I run the code in the class comments of the project.

A line that ends in a comment, such as `text string. ""'Hello'""`, is also compared: the expression has to print as the comment says.
"
Class {
	#name : 'YExampleTest',
	#superclass : 'YTestCase',
	#category : 'Yjs-Tests-Whole library',
	#package : 'Yjs-Tests',
	#tag : 'Whole library'
}

{ #category : 'running' }
YExampleTest >> checkedLine: aString [
	"Answer the line, which compares its result when it ends in a comment that says it."

	| start |
	(aString endsWith: '"') ifFalse: [ ^ aString ].
	start := aString findString: '. "'.
	(start = 0 or: [ aString first isSeparator ]) ifTrue: [ ^ aString ].
	^ String streamContents: [ :stream |
			  stream
				  << 'check value: (';
				  << (aString first: start - 1);
				  << ') printString value: ';
				  print: ((aString copyFrom: start + 3 to: aString size - 1) copyReplaceAll: '""' with: '"');
				  << '.' ]
]

{ #category : 'running' }
YExampleTest >> codeIn: aString [
	"Answer the text of each fenced block that is there to run."

	| blocks block |
	blocks := OrderedCollection new.
	aString lines do: [ :line |
			(line beginsWith: '```')
				ifTrue: [
						block ifNil: [ block := OrderedCollection with: line ] ifNotNil: [
								(self isToRun: block removeFirst) ifTrue: [ blocks add: (String cr join: block) ].
								block := nil ] ]
				ifFalse: [ block ifNotNil: [ block add: line ] ] ].
	^ blocks
]

{ #category : 'running' }
YExampleTest >> isToRun: aString [
	"Answer whether the block that begins with this line is an example, and nothing that only the reader should do."

	^ aString = '```smalltalk'
]

{ #category : 'running' }
YExampleTest >> programsIn: aString [
	"Answer the examples of a class comment. Code that declares its variables starts another program, and the rest goes on with the one before it."

	| programs |
	programs := OrderedCollection new.
	(self codeIn: aString) do: [ :code |
			programs add: ((programs isEmpty or: [ code trimLeft beginsWith: '|' ])
					 ifTrue: [ code ]
					 ifFalse: [ programs removeLast , String cr , code ]) ].
	^ programs
]

{ #category : 'running' }
YExampleTest >> runExamplesOf: aPackageName [

	aPackageName asPackage definedClasses do: [ :class |
		(self programsIn: class comment) do: [ :program | self runProgram: program ] ]
]

{ #category : 'running' }
YExampleTest >> runProgram: aString [
	"Run one program. A block takes what a line answers and what its comment says."

	| code |
	code := String streamContents: [ :stream |
			        stream << '[ :check | '.
			        aString lines do: [ :line |
					        stream
						        << (self checkedLine: line);
						        cr ].
			        stream << ' ]' ].
	(self class compiler evaluate: code) value: [ :actual :expected | self assert: actual equals: expected ]
]

{ #category : 'tests' }
YExampleTest >> testCore [

	self runExamplesOf: 'Yjs-Core'
]

{ #category : 'tests' }
YExampleTest >> testTests [

	self runExamplesOf: 'Yjs-Tests'
]
