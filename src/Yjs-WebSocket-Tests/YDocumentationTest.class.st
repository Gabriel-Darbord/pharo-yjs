"
I run the examples in the README and in `docs/` of the repository.

`YJS_REPOSITORY` names the folder of the repository, and without it my test is skipped. Only the blocks marked as `smalltalk` run. The ones marked as `st` are for the reader: they load the project or start a server that stays.

"
Class {
	#name : 'YDocumentationTest',
	#superclass : 'YExampleTest',
	#category : 'Yjs-WebSocket-Tests',
	#package : 'Yjs-WebSocket-Tests'
}

{ #category : 'tests' }
YDocumentationTest >> testDocumentation [

	| repository |
	repository := (OSEnvironment current at: 'YJS_REPOSITORY' ifAbsent: [ self skip: 'YJS_REPOSITORY is not set' ]) asFileReference.
	{ (repository / 'README.md') } , (repository / 'docs' filesMatching: '*.md') do: [ :file |
		(self programsIn: file contents) do: [ :program | self runProgram: program ] ]
]
